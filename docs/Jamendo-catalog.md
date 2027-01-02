# Jamendo catalog (development)
 
RaceItUp has a registered non-commercial Jamendo developer application. This
opt-in catalog screen uses the public read metadata API; it does not retrieve
audio or embed remote playback. The built-in 20-song score remains unchanged.
 
Open Settings → Jamendo catalog, choose a genre and Browse. The public game
uses the RaceItUp metadata relay, not a Client ID embedded in the game.
For native developer-only diagnostics, set `RACEITUP_JAMENDO_CLIENT_ID`. Client secrets and OAuth are not needed. Do not
commit a Client ID, Client Secret, or tokens to source control. Browser
deployments should use an approved credential-handling configuration before
shipping. Results open the selected track on Jamendo itself.
 
In-game radio playback is not enabled. Before adding authorized music files,
verify the provider terms and obtain rights covering the intended use in the
game. Do not assume catalog availability is permission to use an audio file.

## Live API verification — 2027-01-02

A direct HTTPS metadata query using the registered application's Client ID
returned status `success`, code 0 and one electronic track with its track ID,
artist and Creative Commons license URL. No remote audio was fetched.
The development shell could not resolve the API hostname, so a connected
Chrome browser was used to verify the endpoint. Native in-game networking
and browser cross-origin requests still require an end-to-end packaged test.

Release gates:

- Keep credentials out of distributed JavaScript, executable bundles, source
  control and diagnostics. Configure a credential-holding server-side
  metadata relay or obtain a provider-approved client configuration.
- The developer account is registered for non-commercial use; any monetized
  deployment requires review with Jamendo.
- Obtain user-provided audio and documented rights covering playback in the
  intended game before enabling an in-game playlist. Do not cache provider
  audio as an offline fallback; the existing original soundtrack is separate.
- Validate both packaged builds and complete the release regression suite.

## Relay staging and security

The browser repository contains `server/jamendo/catalog.php`, shared by both
game clients. Deploy separately to `/jamendo/catalog.php` on the RaceItUp
HTTPS host with PHP and cURL enabled. Configure the Client ID in the PHP
server environment and create a private, writable directory outside the
document root; set its absolute path in `RACEITUP_JAMENDO_CACHE_DIR`.
Never include this private directory or credential in a ZIP or web bundle.

The relay accepts only four genre values, returns at most five sanitized
metadata records, and limits successful upstream refreshes per genre to
once every ten minutes (including a failure backoff). It does not transmit
audio links, credentials, or user identifiers to game clients. A failed or
unconfigured relay leaves the original soundtrack active. Test locally
with `php tests/jamendo_relay.php` from the browser repository. Do not
enable public discovery until the production relay is configured and
verified. No live audio is retrieved or played.
