# Komet E2EE v2 — wire and state formats

All integers are big-endian. `‖` is concatenation. Sizes are in bytes.
The transport is an ordinary MAX chat message: binary blobs travel as
base32 over the 32 lowercase Cyrillic letters (`а`–`я` without `ё`),
cut into 4–8 letter words by spaces. Decoding ignores whitespace and case.

## Primitives (monocypher 4)

| Purpose | Primitive |
|---|---|
| Identity | EdDSA over Curve25519 with BLAKE2b (`crypto_eddsa_*`) |
| Identity DH key | `crypto_eddsa_to_x25519(pub)`; secret = `trim_scalar(BLAKE2b-512(seed)[0..32])` |
| Ephemeral / ratchet keys | X25519 generated with `crypto_elligator_key_pair`; the 32-byte Elligator representative is what goes on the wire, `crypto_elligator_map` recovers the point |
| Message AEAD | ChaCha20-Poly1305 IETF (12-byte nonce), one-shot |
| Local seal, export | XChaCha20-Poly1305 (24-byte nonce) |
| Hash / PRF | BLAKE2b, keyed BLAKE2b |
| Passphrase KDF (export only) | Argon2id, 1 lane, random 16-byte salt |

Every X25519 output is compared against 32 zero bytes; a zero result is
rejected (`KC_ERR_BAD_PEER`).

### HKDF-BLAKE2b

```
PRK  = BLAKE2b-256(key = salt, msg = ikm)         salt defaults to 32 zero bytes
T(i) = BLAKE2b-256(key = PRK, msg = T(i-1) ‖ info ‖ u8(i))   i ≥ 1, T(0) = ""
OKM  = T(1) ‖ T(2) ‖ …
```

```
KDF_RK(rk, dh)   = HKDF(salt = rk, ikm = dh, info = "komet-v2/rk", 64)  → rk' ‖ ck
KDF_CK(ck)       : mk = BLAKE2b-256(key = ck, msg = 0x01), ck' = BLAKE2b-256(key = ck, msg = 0x02)
KDF_MK(mk)       = HKDF(salt = 0, ikm = mk, info = "komet-v2/mk", 44)  → key32 ‖ nonce12
```

## Identity

`identity` (64) = `seed32 ‖ public32` — exactly monocypher's EdDSA secret key.
Stored in the platform secure storage; only `public32` ever leaves the device.

## Handshake (138 bytes)

```
ver = 0x02 ‖ type ‖ offer_id8 ‖ IK32 ‖ EK_repr32 ‖ sig64
type: 0x01 OFFER, 0x02 ANSWER
```

* `offer_id` — 8 random bytes chosen by the initiator, copied into the ANSWER.
* `IK` — sender's identity public key. `EK_repr` — Elligator representative of a fresh X25519 key.
* OFFER signature message: `"komet-v2/offer" ‖ chat_id i64 ‖ from_id i64 ‖ to_id i64 ‖ bytes[0..74)`.
* ANSWER signature message: `"komet-v2/answer" ‖ chat_id ‖ from_id ‖ to_id ‖ bytes[0..74) ‖ BLAKE2b-256(OFFER)`.

The chat id and both user ids are signed, so an OFFER cannot be reflected to
its author or moved into another dialog. On the wire the handshake is the last
line of the message; any preceding lines are a human-readable prefix that the
official client shows as-is (`kc_handshake_decode` takes the last line when the
whole text does not decode).

### Shared secret

```
DH1 = DH(IK_A, EK_B)   DH2 = DH(EK_A, IK_B)   DH3 = DH(EK_A, EK_B)
SK  = HKDF(salt = 0, ikm = 0xFF*32 ‖ DH1 ‖ DH2 ‖ DH3,
           info = "komet-v2/sk" ‖ BLAKE2b-256(OFFER ‖ ANSWER), 96)
    = RK0 ‖ CK_B0 ‖ OK
```

* Bob (answerer): `DHs = EK_B`, `CKs = CK_B0`, no `DHr`, no `CKr`. He can send immediately.
* Alice (initiator): `DHr = EK_B`, `CKr = CK_B0`, then performs a sending DH step with a fresh key.
* `OK` is the header mask key (see below).

Rejections: bad signature, wrong ids, `offer_id` already used by the existing
session (`KC_ERR_REPLAY`), ANSWER whose `offer_id` does not match the pending
OFFER, pending state that does not belong to the accepting identity.

The ANSWER signature only proves the message matches the identity key it carries,
so an unpinned responder is whoever answers first. `kc_session_accept` therefore
takes an `expected_peer` key: pass the peer's identity key from a previous session
to reject a substituted responder with `KC_ERR_BAD_PEER`, or NULL on first contact,
where the responder is taken on trust and only an out-of-band fingerprint
comparison can catch a substitution. The application pins it whenever it has ever
seen the peer, and routes `KC_ERR_BAD_PEER` to the same user-consent gate the OFFER
path uses.

## Double Ratchet

Textbook Double Ratchet with these choices:

* The sender-side DH step is deferred: receiving a new ratchet key sets
  `needs_dh`; the next `encrypt` generates the new key pair (it is the only call
  that receives randomness). Semantically identical to performing it at receive time.
* Two separate limits. `KC_SESSION_MAX_ADVANCE = 65536` is how far a chain is
  walked for one message; a counter beyond it is `KC_ERR_TOO_MANY_SKIPPED`, which
  bounds the work a forged counter can buy while still covering a real offline
  backlog. `KC_SESSION_MAX_SKIP = 256` is how many of the resulting message keys
  are kept, oldest evicted first, which bounds the state size.
* Entering a new epoch walks the *previous* chain without the error: a hole in it
  can no longer be caught up, and those messages are already lost, so refusing to
  move past them would wedge the receiving direction permanently instead.
* Message keys are deleted on use. A repeated `n` under the current receiving
  chain is `KC_ERR_REPLAY`; a repeated message from an older epoch fails as
  `KC_ERR_WRONG_KEY`.
* All work happens on a copy; the caller's state is rewritten only after the AEAD verified.
* `force_dh` (set on every session that comes out of an export) makes the next
  `encrypt` perform a voluntary DH step so an imported device never continues a
  chain the exporting device may have advanced.

## Message envelope

```
repr32 ‖ ctr8 ‖ ciphertext ‖ tag16
ctr8 = (pn u32 ‖ n u32) XOR BLAKE2b(key = OK, msg = repr32, 8)
AAD  = 0x02 ‖ chat_id i64 ‖ sender_id i64 ‖ repr32 ‖ ctr8
body = content_type u8 ‖ payload ‖ 0x80 ‖ 0x00… (to a multiple of 32)
key32 ‖ nonce12 = KDF_MK(mk)
```

* The counter mask hides `pn`/`n` from the server and removes the zero-byte
  pattern a regex could match. It is obfuscation, not header encryption.
* `content_type`: `0x01` UTF-8 text, `0x02` file ticket, `0x03` control.
* Minimum envelope: 88 bytes. Maximum payload: 414 bytes, so the message stays
  under 1000 characters after encoding.
* A v2 envelope starts with 32 uniformly random bytes. It collides with the
  legacy `4B 01` prefix with probability 2⁻¹⁶; when a dialog has a session, try
  v2 first and fall back to legacy.

### File ticket (`content_type = 0x02`)

`key32 ‖ nonce12 ‖ size u64 ‖ name (UTF-8, rest of the payload)`. The
ciphertext itself is uploaded as an ordinary MAX file attachment of the same
message, named `photo_<stamp>.kce`; the ticket is the message text. Photos are
re-encoded to PNG before sealing so the bytes survive verbatim.

### Handshake messages as seen in the chat

The wire text is `<prefix line>\n<blob>`. Komet uses these prefixes so an
official client shows something readable:

* OFFER: `🔐 Komet: запрос сквозного шифрования. Откройте этот чат в Komet, чтобы принять.`
* ANSWER: `🔐 Komet: сквозное шифрование включено.`
* After the ANSWER arrives the initiator edits its OFFER message to
  `🔐 Komet: запрос сквозного шифрования.` (cosmetic; the server keeps edit history).

Simultaneous offers: the offer of the participant with the smaller user id wins;
the other side answers it and drops its own pending state.

## Files

Plaintext is cut into 65536-byte chunks. One `crypto_aead_ctx` (IETF, file key,
file nonce) is used for the whole file; monocypher rotates the key after every
chunk, so chunks only decrypt in order. Each chunk on the wire is
`ciphertext ‖ tag16` with no header.

```
AD(i, last) = "komet-v2/file" ‖ i u32 ‖ last u8
```

The writer may emit a full-size last chunk or an empty final chunk when the
size is a multiple of 65536; the reader treats anything with more than 65552
bytes remaining as a full non-final chunk. `kc_file_seal_bound` is an upper bound.

## Session state (`fmt = 0x01`, 304 + 68·nskip bytes)

```
fmt ‖ flags ‖ chat_id i64 ‖ my_id i64 ‖ peer_id i64 ‖ offer_id8 ‖ peer_ik32
‖ rk32 ‖ ok32 ‖ dhs_priv32 ‖ dhs_repr32 ‖ dhr_repr32 ‖ cks32 ‖ ckr32
‖ ns u32 ‖ nr u32 ‖ pn u32 ‖ nskip u16 ‖ nskip × (dhr_repr32 ‖ n u32 ‖ mk32)

flags: 0x01 force_dh, 0x02 initiator, 0x04 has_dhr, 0x08 has_ckr, 0x10 needs_dh
```

Pending state after OFFER (203 bytes):
`fmt=0x01 ‖ chat_id ‖ my_id ‖ peer_id ‖ offer_id8 ‖ ek_priv32 ‖ OFFER138`.

Both blobs are secrets. Applications keep them in SQLite wrapped with `kc_local_seal`.

## Local seal

`nonce24 ‖ XChaCha20-Poly1305(key, nonce, aad = caller label) ‖ tag16`.
The key is 32 random bytes held in the platform secure storage, one per account.

## Export (device transfer)

```
ver = 0x01 ‖ salt16 ‖ memory_kib u32 ‖ passes u32 ‖ nonce24 ‖ ciphertext ‖ tag16
key = Argon2id(passphrase, salt, memory_kib, passes, lanes = 1)
AAD = the 49-byte header
container = count u32 ‖ (len u32 ‖ item)*      item 0 = identity, others = session states
```

`kc_export_open` sets `force_dh` on every session item. The exporting device
must stop using the exported sessions: the export is a move, not a copy.

## Fingerprint (safety number)

For each party: `h = BLAKE2b-256(0x00 ‖ user_id i64 ‖ IK32)`, then
`h = BLAKE2b-256(h ‖ IK32)` repeated to 5200 iterations; 30 decimal digits from
six 5-byte groups (`group mod 100000`, zero-padded). The two halves are
concatenated in ascending `user_id` order, giving the same 60 digits on both
devices. QR payload: `ver ‖ id_A ‖ IK_A ‖ id_B ‖ IK_B`.

## Classification (`kc_classify_text`)

| Result | Condition |
|---|---|
| `KC_TEXT_OFFER` / `KC_TEXT_ANSWER` | decodes (whole text or last line) to 138 bytes starting `02 01` / `02 02` |
| `KC_TEXT_SESSION` | length ≥ 88 and `(len − 56) mod 32 = 0` |
| `KC_TEXT_LEGACY` | length ≥ 30 and starts `4B 01` |
| `KC_TEXT_NONE` | anything else |

## What the protocol does not hide

The server sees who talks to whom, when, how often and how much; that the
handshake happened; and that a message body is high-entropy Cyrillic. It can
drop or delay anything. An active substitution of the first handshake is only
detectable by comparing fingerprints out of band.
