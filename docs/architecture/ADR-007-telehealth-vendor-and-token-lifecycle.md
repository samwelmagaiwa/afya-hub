# ADR-007: Telehealth vendor and token lifecycle

- **Status:** accepted for development on 28 December 2026. **Not approved for real patients** (see "Open").
- **Decided by:** the platform owner chose Agora. This record adds how it is used.
- **Context:** HCP-ARCH-003 section 25 leaves open whether the video infrastructure is self-hosted or managed, and requires
  an adapter either way. Threat model: [PHASE6D](../security/PHASE6D_THREAT_MODEL.md).

## Decision

1. Video is provided by **Agora** (managed real-time audio and video), reached only through the `VideoProvider` port of the
   telehealth module. No other module, and no REST response other than the join token, mentions Agora.
2. **Join tokens** are Agora AccessToken2, built on the server with Agora's published token builder
   (`io.agora:authentication` 2.1.3, "AGORA SDK License"):

   | Property | Value |
   |---|---|
   | Lifetime | 10 minutes by default, 15 at most; token and privileges expire together |
   | Bound to | one random channel per session, one random participant number per side |
   | Rights | join, publish audio, publish video |
   | Issued to | the professional at any time in the window; the patient only after admission |
   | Renewal | a new call to the token route, which repeats every check |

3. **Revocation** uses Agora's channel management REST API, `POST https://api.agora.io/dev/v1/kicking-rule` with the
   `join_channel` privilege: by channel and participant number to remove one person, by channel to close a session. The ban
   lasts longer than any token that could still be valid. Failed calls are retried until that point.
4. **Media encryption** with a per-session AES-256-GCM (`aes-256-gcm2`) key and salt issued by our server.
5. **Recording is off**: Cloud Recording is not enabled, and no code calls it.
6. **In the app**, the SDK is `agora_rtc_engine` 6.6.4 behind the `VideoEngine` interface, on Android and iOS only, with
   `permission_handler` for the camera and microphone. Encryption is switched on before joining, and the app does not join
   if that fails. It subscribes only to the other side's participant number, and the SDK's log file is switched off. The
   SDK's screen-sharing module and its phone-state permission are left out of the Android app.

## Credentials (server side only)

| Variable | What it is | Needed for |
|---|---|---|
| `AGORA_APP_ID` | project identifier, not secret; sent to the app with a token | tokens |
| `AGORA_APP_CERTIFICATE` | **secret**; signs tokens | tokens |
| `AGORA_CUSTOMER_ID` | REST API key, **secret** | ejection |
| `AGORA_CUSTOMER_SECRET` | REST API secret, **secret** | ejection |

The REST API does not accept the App Certificate: it needs the separate key pair from the Agora Console. Rotate any
credential that has been shown to anyone, including in a screenshot.

## Agora Console settings required

- The project uses **App ID + token** authentication. With the certificate disabled anyone holding the App ID can join.
- **Co-host token authentication** is on, so publish rights in a token are enforced.
- Cloud Recording is **off**.

## Live checks before real use (not possible without a project)

1. A participant removed by rule leaves the channel; measure how long it takes.
2. The same token cannot rejoin while the rule lasts.
3. A token cannot join with a different participant number or channel.
4. A participant is removed when the privilege expires.
5. Closing by channel name removes everyone already inside.

## Alternatives

| Option | Why not |
|---|---|
| Self-hosted WebRTC (media and TURN servers) | the team would run and secure real-time media infrastructure; the architecture advises against it at the start |
| Another managed provider | the owner chose Agora; the port keeps a change contained |
| Long-lived tokens | a copied token would work for the whole consultation and beyond |
| No media encryption | the processor relaying media could technically read it |

## Consequences

- A dependency on one vendor's SDK in the app and REST API on the server.
- Agora's server-side features that need to read media (Cloud Recording, transcription) do not work with this encryption
  without giving them the key; that would need a new decision.
- If Agora's REST API is unreachable, removal waits for token expiry, at most 15 minutes.

## Open

- **Data processing location** and the **PDPC cross-border assessment**, data processing agreement and patient notice.
- Clinical approval of the remote-care notice.
- Pricing and service levels.
