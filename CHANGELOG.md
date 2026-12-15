# 1.1.15

- [test](test/Makefile) Now polls `core waitfullybooted` (timeout `TST_W8T`) instead of fixed sleeps.
- [test](test/Makefile) Now runs `autoban` also in test 4 (xtra).
- [test](test/Makefile) Target `test-all` now ends with `test-down`, removing the test network.
- [test](test/Makefile) Removed unused acme, imap/pop3, volume and `PBXV_ENV` leftovers.
- [test](test/Makefile) Tests (1) to (4) no longer publish ports on the host, which made them fail when a port, such as 5060 or 8080, was already in use. Removed `EXP_ENV` and `PBX_SIPP`, `PBX_SIPS`, `PBX_RTPP` and `PBX_SMSP`.
- [test](test) Removed unused `ssl.mk` and the `ssl` and `acme` directories.
- [build](Makefile) Removed nonexistent target `test-up` from `TST_TGTE`.
- [test](test/Makefile) Added test (5), a SIP call with audio between two instances, verifying that RTP packets are received.
- [test](test/Makefile) Added test (6), verifying that autoban jails an address after repeated failed logins and drops its packets, while another address can still call.
- [test](test/Makefile) Added test (7), verifying WebSMS: an SMS posted to `websmsd` reaches a phone as a SIP MESSAGE, and a SIP MESSAGE from a phone to an external number is posted to a mock ITSP by `websms`.
- [test](test/Makefile) Added test (8), verifying PrivateDial call routing: a phone calls another phone, a phone calls a national number, which is prefixed with the country code and dialed using the trunk, and the trunk calls a phone.
- [test](test/Makefile) Added test (9), verifying PrivateDial voice mail: a caller to a busy phone leaves a voice message, which is emailed, with the recording attached, to a mock SMTP server and then deleted.
- [test](test/Makefile) Added test (10), a SIP call using TLS signaling and SDES-SRTP media: pbx-c calls pbx-b using TLS, with the self-signed certificate generated at startup, and both require SRTP. Verifies that the INVITE is sent using TLS, that both offer and answer have `RTP/SAVP` with `a=crypto`, and that RTP packets are received.
- [test](test/Makefile) Added test (11), verifying the AutoBan command line and state: `autoban add`, `del`, `list`, `show` and `help`, addresses given directly or taken from other sets, that an invalid address is reported, with exit status 1, and skipped, while valid ones are added, that a jailed address is released after the jail time but stays on parole, that the sets are kept across a restart, and that the blacklist drops and the whitelist accepts packets.
- [test](test/Makefile) Added test (12), verifying persistent storage and environment variables: a container using a volume at `/srv` seeds the configuration and applies `SYSLOG_LEVEL`, `WEBSMSD_PORT`, `TLS_KEYBITS` and `TLS_CERTDAYS`, and a new container using the same volume does not seed again, so it keeps the changed configuration, the certificate and the AutoBan state, and applies the defaults. It also verifies that an AutoBan state file saved by earlier versions, holding the whole nftables ruleset, still restores the state.
- [test](test/Makefile) Added test (13), verifying the WebSMS options, using the configurations in `test/config/websms`. `websms` posts to the mock ITSP using `auth_method` `plain`, `basic` and `zadarma`, renamed keys, `val_numform`, `val_static`, `val_unicode` and `resp_check`, and the 4th argument selecting the configuration. `websmsd` acknowledges by path, decodes JSON fields, refuses unknown paths, incomplete requests and unlisted addresses, also behind a proxy, and answers echo requests.
- [test](test/config/itsp.php) The mock ITSP now also saves the path, `Authorization` header and body of the last request, and responds with `/tmp/itsp.resp`, if it exists.
- [test](test/Makefile) Added test (14), a SIP echo call to `sip:4444@sip2sip.info`. It needs internet access and is not part of `test-all`.
- [build](.github/workflows/testimage.yml) Now also runs test (14), with `continue-on-error`.
- [test](test/Makefile) Tests (5) to (10) and (14) use the `full` image with `CAP_ENV`, so calls pass the autoban nftables rules.
- [test](test/Makefile) Tests (5) to (10) now reload the PJSIP wizard in each container once all have booted. Asterisk resolves the host names in `remote_hosts` only when loading its configuration, so pbx-a, started before pbx-b, could fail to identify calls from pbx-b, making test (8) fail on some hosts.
- [repo](README.md) Proofread documentation and code comments.
- [repo](README.md) Section Persistent storage now explains that a bind mount of an empty host directory at `/srv` makes seeding fail, since, unlike for a named volume, docker does not copy the directories in `/srv` there, and how to populate the directory first.
- [asterisk](src/asterisk/config/modules.conf) Now sets `noload => res_pjsip_transport_websocket.so`. Otherwise pjproject runs out of module slots and `res_pjsip_messaging` fails to load, breaking SIP MESSAGE and thus SMS. Existing installations keep their `modules.conf`, so add this line manually.
- [asterisk](src/asterisk/config/modules.conf) Now also sets `noload` for modules that fail to load or need configuration files not provided, mainly those depending on ARI, which is not loaded: `app_stasis`, `app_stasis_broadcast`, `res_stasis_broadcast`, `chan_websocket`, `res_websocket_client`, `res_aeap`, `res_speech_aeap`, `res_http_media_cache`, `res_config_sqlite3` and `res_fax_spandsp`. This removes error messages at startup. Existing installations keep their `modules.conf`, so add these lines manually.
- [asterisk](src/asterisk/config) Added the configuration files `acl.conf`, `cdr.conf`, `cel.conf` and `udptl.conf`, which hold no settings, so that Asterisk no longer logs at startup that they are missing. Existing installations keep their configuration files, so copy these files manually.
- [privatedial](src/privatedial/config/extensions_local.conf) BREAKING. Renamed the global `CONTRY_CODE` to `COUNTRY_CODE`. Existing installations keep their configuration files, but when merging the new `extensions.conf`, also rename `CONTRY_CODE` to `COUNTRY_CODE` in `extensions_local.conf`.
- [privatedial](src/privatedial/config/extensions.conf) Fixed the typo `${endpoint)}` in the log message of the voice mail greeting menu option 4, recording the account name. Existing installations keep their `extensions.conf`, so fix this line manually.
- [repo](README.md) Section on `SYSLOG_LEVEL` now states which level shows Asterisk errors, warnings, notices and verbose messages in `docker container logs`.
- [autoban](src/autoban/php/nft.class.inc) Fixed AutoBan state being lost when the container is recreated, for example by `docker compose up` after an upgrade. `autoban` and `autoband` saved the whole nftables ruleset, including the table Docker uses for its DNS, which nft cannot load. The new container then did not load the state file at all, so it had no `autoban` table and dropped no packets. Now only the `autoban` table is saved.
- [autoban](src/autoban/entry.d/50-autoban-read-nftfile) If the state file does not load, now loads only its `autoban` table, so state files saved by earlier versions still load. If that also fails, loads the seed, so the `autoban` table always exists.
- [build](Dockerfile) Now builds for any platform with an `alpine` base image. The new stage `codecs` selects the G.723.1 and G.729 binaries matching the target platform. Binaries only exist for x86, so only `amd64` images include these codecs.
- [autoban](src/autoban/php/autoban.php) `autoban add` now checks the given addresses. It reports and skips invalid ones, and adds the valid ones. Before, the check was not done, and an invalid address made `nft` reject the whole command, so no address was added. `autoban add` and `autoban del` now exit with status 1 if an address is invalid or `nft` fails.
- [build](Makefile) New variables `BLD_PLAT` (default `linux/amd64`) and `BLD_PLATS`, and new targets `build-plats`, building for all platforms in `BLD_PLATS`, and `binfmt`, registering QEMU emulation on the host.
- [build](Makefile) Codec binaries are now downloaded under their original names and verified against the published `MD5SUM`. `sub/codecs/module` is no longer used.
- [test](test/Makefile) Tests (5) to (10) now also qualify the trunk of each other container until it is available, once all have booted. A contact that could not be resolved at startup stays unavailable until the next qualify, a minute later, so calls to it failed, making test (5) fail on some runs.

# 1.1.14

- [build](Makefile) Now uses alpine:3.25 (asterisk:22.11.0).
- [build](Makefile) Now sets `PHP_VER=php85`.
- [build](Makefile) Now sets `BLD_CVER ?= ast220` to match codec and asterisk versions.
- [build](Dockerfile) Removes `asterisk-alsa` because the package is no longer available.
- [build](sub/module/phpami) Updates the `phpami` submodule to the latest version (1.1.5).
- [asterisk](src/asterisk/config/musiconhold.conf) Now sets `directory=/var/lib/asterisk/moh`.

# 1.1.13

- [build](Makefile) Now use alpine:3.23 (asterisk:20.15.2).
- [build](Makefile) Updated target `clean`.
- [privatedial](src/privatedial) Fixed typo.
- [demo](demo/Makefile) Fixed target `sound_2`.
- [demo](demo/Makefile) Added target `netstat`.

# 1.1.12

- [build](Makefile) Now use alpine:3.22 (asterisk:20.11.1).

# 1.1.11

- [build](Makefile) Now use alpine:3.21 (asterisk:20.11.0).
- [build](Makefile) Switch to php84.

# 1.1.10

- [build](Makefile) Now use alpine:3.20 (asterisk:20.9.3).
- [asterisk](src/asterisk/config/modules.conf) Add modules that are not loaded by default helping to get rid of error messages during startup.
- [asterisk](src/asterisk/config/console.conf) Add `console.conf` so we can use `chan_console.so` since `chan_alsa.so` will be removed in asterisk:21.
- [demo](demo/Makefile) Now use `chan_console.so` since `chan_alsa.so` will be removed in asterisk:21.

# 1.1.9

- [build](Makefile) Now use alpine:3.20 (asterisk:20.8.1).
- [build](Dockerfile) Switch to php83.
- [demo](demo) Fixed target `apk_list`.

# 1.1.8

- [build](Makefile) Due to changed behavior with docker 26, files are now copied on the host instead of being hard-linked.
- [build](Makefile) Now set `BLD_CVER ?= ast200` to match codec and asterisk versions.
- [demo](demo/docker-compose.yml) Remove obsolete element `version` in docker-compose.yml.

# 1.1.7

- [build](Makefile) Now use alpine:3.19 (asterisk:20.5.2).
- [build](Dockerfile) Switch to php82 and make it a build argument: `--build-arg PHP_VER=php82`.
- [build](Makefile) Now set `DOCKER_BUILDKIT=1` since we don't use special symbolic links.
- [build](bld.mk) Harmonize [bld.mk](bld.mk) between repositories.
- [build](dkr.mk) Harmonize [dkr.mk](dkr.mk) between repositories.
- [docker](src/docker) Added switch to set run as user [docker-service.sh](src/docker/bin/docker-service.sh).
- [docker](src/docker) Improve debug message in [docker-service.sh](src/docker/bin/docker-service.sh).


# 1.1.6

- [build](Makefile) Now use alpine:3.18 (asterisk:18.15.1).
- [build](Dockerfile) Removed unavailable package.

# 1.1.5

- [github](.github/workflows/testimage.yml) Now use GitHub Actions to test image.
- [demo](demo/Makefile) Now depend on the docker-compose-plugin.
- [build](Makefile) Set `DOCKER_BUILDKIT=0` to make `docker build` handle our symbolic links as we intended.

# 1.1.4

- [privatedial](src/privatedial) Allow all TLS protocols in the `minivm-send` bash script.
- [test](test/Makefile) Now also test that PHP is set up correctly.

# 1.1.3

- [repo](src) Fix the bug; websms and autoban not working. We need to use softlinks to ../../share/php81/.
- [docker](README.md) Corrected misspelling.

# 1.1.2

- [build](Dockerfile) Fix the bug; websmsd not working. We need to set DOCKER_PHP_DIR=/usr/share/php81.

# 1.1.1

- [build](Makefile) Now use alpine:3.17 (asterisk:18.15.0).
- [build](Dockerfile) Switch to php81.
- [test](.travis.yml) Updated dist to jammy.

# 1.1.0

- [build](Makefile) Now use alpine:3.16 (asterisk:18.11.2).
- [build](Dockerfile) Switch to php8.
- [demo](demo) Switch to php8.
- [privatedial](src/privatedial) BREAKING. In `extensions.conf` now use `APP_SMS = /usr/local/bin/websms`.

# 1.0.0

- [docker](src/docker) Now use alpine:3.15 (asterisk:18.2.2).
- [autoban](src/autoban) Let autoban manipulate nft without breaking docker networking. Since docker 5:20.10 container DNS resolve is based on nft rules (with iptables-nft) which autoban's nft implementation interfered with resulting in container unable to resolve network names.
- [autoban](src/autoban) Now use DOCKER_NFT_DIR=/etc/nftables.d.
- [autoban](src/autoban) Only load `.nft` files if nft is installed.
- [build](Makefile) Now push images to registry.
- [demo](demo) Updated demo to also work with docker-compose >= 2.
- [test](test/Makefile) Added container name-space network inspection targets.

# 0.9.9

- [docker](src/docker) Now use alpine:3.14 (asterisk:18.2.2).
- [docker](ROADMAP.md) Use [travis-ci.com](https://travis-ci.com/).

# 0.9.8

- [autoban](src/autoban) Let autoband handle AMI connection failures nicely.

# 0.9.7

- [docker](src/docker) Now use alpine:3.13 (asterisk:18.1.1).
- [test](test/Makefile) Move tests into test dir.

# 0.9.6

- [repo](hooks) Fixed bug in hooks/pre_build. Use curl in `make pre_build`.

# 0.9.5

- [codec](sub/codec) Provide the [G.729](https://en.wikipedia.org/wiki/G.729) and [G.723.1](https://en.wikipedia.org/wiki/G.723.1) audio codecs.
- [codec](sub/codec) Improved handling of codec versions (`BLD_CVER` in Makefile).

# 0.9.4

- [websms](src/websms) Use `prox_addr = 172.16.0.0/12,192.168.0.0/16` by default.

# 0.9.3

- [acme](src/acme) Introduce `ACME_POSTHOOK="sv restart asterisk"` and run that after we have updated the certificates.
- [docker](src/docker) Don't move `DOCKER_APPL_SSL_DIR=$DOCKER_SSL_DIR/asterisk` to persistent storage. Data there is updated at container startup anyway. Moreover there is no need to remove old data when it is updated.
- [privatedial](src/privatedial) In `pjsip_transport.conf` set `method=tlsv1_2` to harden TLS.

# 0.9.2

- [docker](src/docker) Use the native envvar `SVDIR` instead of `DOCKER_RUNSV_DIR`.
- [docker](src/docker) Update docker-common.sh.
- [docker](src/docker) Now use docker-config.sh.
- [docker](src/docker) Update docker-entrypoint.sh.
- [docker](src/docker) Update docker-service.sh.
- [docker](src/docker) Now use DOCKER_ENTRY_DIR=/etc/docker/entry.d and DOCKER_EXIT_DIR=/etc/docker/exit.d.
- [docker](Makefile) Improved smoke test.
- [acme](src/acme/bin/acme-extract.sh) Update module.
- [privatedial](src/privatedial) Breaking change. Now use `cert_file=/etc/ssl/asterisk/cert.pem` and `priv_key_file=/etc/ssl/asterisk/priv_key.pem`

# 0.9.1

- [repo](hooks) Added hooks/pre_build which assembles files from sub-modules.
- [repo](.travis.yml) Revisited `.travis.yml`.
- [docker](README.md) Proofread documentation.
- [docker](README.md) Fixed broken hyperlinks in documentation.

# 0.9.0

- [privatedial](src/privatedial) Break out endpoints from pjsip_wizard.conf to pjsip_endpoint.conf.
- [privatedial](src/privatedial) Use Hangup() instead of Goto() when entering extension `h`.
- [privatedial](src/privatedial) Work around bug in [MinivmGreet()](https://wiki.asterisk.org/wiki/display/AST/Asterisk+16+Application_MinivmGreet).
- [privatedial](src/privatedial) Renamed dialplan contexts.
- [privatedial](src/privatedial) Dialplan `[sub_voicemail]` now handles CHANUNAVAIL correctly.
- [privatedial](src/privatedial) Added `endpoint/bind_rtp_to_media_address = yes`
- [docker](README.md) Complete documentation.
- [docker](src/docker) Now use alpine:3.12 (asterisk:16.7.0).
- [websms](src/websms) `WEBSMSD_PORT=80` sets PHP web server port, used by WebSMS.
- [repo](src) Harmonized file names in `entry.d` and `exit.d`.
- [repo](sub) Use git submodule for third party projects.

# 0.8.0

- [websms](src/websms) Harmonized configuration parameter names.
- [websms](src/websms) Harmonized function names.
- [websms](src/websms) Facilitate static key-value pairs, `val_static = "key1=value1,key2=value2"`.
- [websms](src/websms) Parameter `val_numform`, now takes `E.164` (omit +) and `E.123`.
- [websms](src/websms) Improved Unicode configuration, allowing `val_unicode = "key=value"`.
- [websms](src/websms) Added authorization methods, `plain` and `none`.
- [websms](src/websms) Allow multiple API interfaces to be configured.
- [websms](src/websms) Now accept incoming message with null body.
- [websms](src/websms) Code clean up.
- [privatedial](src/privatedial) Use set_var=TRUNK_ENDPOINT to set outgoing target for each endpoint individually.
- [privatedial](src/privatedial) Don't use `endpoint/from_user`, it overwrites CallerID.

# 0.7.0

- [acme](src/acme/bin/acme-extract.sh) Support both v1 and v2 formats of the acme.json file.
- [acme](src/acme/entry.d/50-acme-monitor-tlscert) Support both host and domain wildcard TLS certificates.
- [websms](src/websms) Complete documentation.
- [privatedial](src/privatedial) Advancing documentation.
- [docker](README.md) Advancing documentation.
- [docker](src/notused) Cleanup `src/notused`.
- [docker](src/docker) Consolidate common functions in src/docker/bin/docker-common.sh.

# 0.6.0

- [docker](Dockerfile) Audio via PulseAudio.
- [docker](src/docker) Now use alpine:3.11 (asterisk:16.6.2).
- [demo](demo) Added demo.
- [demo](demo) Enabled audio via PulseAudio socket and cookie.
- [demo](demo) Use host timezone by mounting /etc/localtime.
- [websms](src/websms) Updating documentation.
- [privatedial](src/privatedial) Added demo-echotest in IVR.
- [privatedial](src/privatedial) Fixed initiation issue for minivm.

# 0.5.2

- [websms](src/websms) Fixing bugs related to special characters in SMS messages
- [websms](src/websms) Added `val_unicode` parameter. Set to `ucs-2` to make sure all characters are within the Unicode BMP (up to U+FFFF).
- [websms](src/websms) Updating documentation.
- [websms](src/websms) Refactoring of `astqueue.class.ini` to better cope with message encoding.
- [privatedial](src/privatedial) added `sub_decode_body` to cope with encoded messages.

# 0.5.1

- [docker](Makefile) Enable PHP profiling using xdebug.
- [autoban](src/autoban) Optimized code with respect to efficiency and speed.
- [autoban](src/autoban) Improved command line options of the shell utility.

# 0.5.0

- [acme](src/acme) Fixed dumpcert.sh leaking to stdout. Have it write to logger instead.
- [autoban](src/autoban) Added shell utility autoban, which helps to manage the NFT state
- [autoban](src/autoban) Updated documentation.
- [autoban](src/autoban) Now write to autoban.nft every time we get a security event and update NFT, so that its state is always preserved.
- [autoban](src/autoban) Code base now refactored and split into autoban.class.inc and nft.class.inc
- [websms](src/websms) Updated documentation.

# 0.4.0

- [privatedial](src/privatedial) Now keep main dial-plan conf files separate.
- [privatedial](src/privatedial) Start to document the PrivateDial dial-plan.
- [autoban](src/autoban) Now don't crash if autoban.conf does not have both an `[autoban]` and an `[nftables]` section.
- [autoban](src/autoban) Renamed autoband.php (it was autoban.php)
- [autoban](src/autoban) Updated documentation.
- [asterisk](src/asterisk) Added Networking section in README.md.

# 0.3.0

- [acme](src/acme) New support for [Let’s Encrypt](https://letsencrypt.org/) TLS certificates using [Traefik](https://traefik.io/) using `ACME_FILE=/acme/acme.json`.
- [asterisk](src/asterisk) Configuration now supports UDP, TCP and TLS and SDES.
- [asterisk](src/asterisk) Generate self-signed TLS certificate.
- [asterisk](src/asterisk) Improved structure of `pjsip_wizard.conf`.
- [asterisk](src/asterisk) Don't answer when device is UNAVAILABLE in `[dp_answer]`
- [docker](src/docker) The [docker-service.sh](src/docker/bin/docker-service.sh) script now has options: down, force, log, name, source, quiet.
- [websms](src/websms) Added `val_numform` parameter. Set to `E164` to strip phone numbers from leading +.

# 0.2.1

- [asterisk](src/asterisk) Sanitize incoming extensions so they are all international
- [asterisk](src/asterisk) Move APP_SMS global to extensions.conf
- [websms](src/websms) Use `$_POST` since `file_get_contents("php://input")` cannot handle multipart/form-data
- [websms](src/websms) Allow IP addr filtering behind proxy by using HTTP_X_FORWARDED_FOR
- [websms](src/websms) websmsd.php parameters are json decoded and searched recursively
- [websms](src/websms) Also support Zadarma POST parameters in websms.class.inc
- [websms](src/websms) Started WebSMS (separate) documentation
- [autoban](src/autoban) Fixed new bug in autoban.class.inc
- [autoban](src/autoban) Added conf sample file autoban.conf.sample

# 0.2.0

- [repo](src) Now reorganize repo files according to which service they provide
- [docker](Dockerfile) alpine 3.10.3 released so now build using alpine:3.10
- [docker](Dockerfile) Added Health check
- [docker](src/docker) Introduce a `SIGTERM` trap in `docker-entrypoint.sh` allowing graceful container termination with `exit.d` script execution
- [docker](src/docker) [docker-service.sh](src/docker/bin/docker-service.sh) now also takes switches -n and -l.
- [docker](src/docker) We now create directory structure when an empty volume is mounted at /srv.
- [asterisk](src/asterisk) Based on live testing updated templates in pjsip_wizard.conf
- [asterisk](src/asterisk) Now use extensions-local.conf to keep all local configurations
- [asterisk](src/asterisk) Fixed typo in rtp.conf
- [websms](src/websms) Retired service sms/d which has been succeeded by websms/d
- [websms](src/websms) New verify POST request in websms.class.inc
- [websms](src/websms) New check source IP address in websms.class.inc
- [autoban](src/autoban) New service Autoban, which listens to security AMI events and dynamically configures nftables to block abusing IPs.
- [autoban](src/autoban) autoban.class.inc (formerly nft.class.inc) is now stateless
- [autoban](src/autoban) Restricting Autoban's AMI access to a minimum
- [autoban](src/autoban) Autoban now has `repeatmult` punishing repeat offenders progressively more severely
- [autoban](src/autoban) Autoban now uses nftables timeouts
- [autoban](src/autoban) Added `entry.d`  and  `exit.d` scripts so that the `nft` state is loaded/saved at container startup/shutdown.

# 0.1.0

- [docker](Dockerfile) Using alpine:3.9 since for alpine:3.10 there are dependency errors reported when asterisk starts.
- [privatedial](src/privatedial) minivm-send bash script simplifies minivm configuration.
