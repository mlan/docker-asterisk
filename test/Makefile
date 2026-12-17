# Makefile
#
# test
#

-include    *.mk

TST_REPO ?= mlan/asterisk
TST_VER  ?= latest
TST_NAME ?= test

NET_NAME ?= $(TST_NAME)-net
NET_ENV  ?= --network $(NET_NAME)

CNT_LIST ?= pbx

PBX_NAME ?= $(TST_NAME)-pbx
PBX_DOM  ?= example.com
PBX_FQDN ?= pbx.$(PBX_DOM)
PBX_CMD  ?= asterisk -r
CAP_ENV  ?= \
--cap-add SYS_PTRACE \
--cap-add=NET_ADMIN \
--cap-add=NET_RAW
PBX_ENV  ?= $(NET_ENV) $(CAP_ENV) $(LOC_ENV) \
--name $(PBX_NAME) \
--hostname $(PBX_FQDN) \
-e SYSLOG_LEVEL=8
TST_W8T  ?= 60

CALL_TGT ?= full
CALL_A   ?= $(TST_NAME)-pbx-a
CALL_B   ?= $(TST_NAME)-pbx-b
CALL_C   ?= $(TST_NAME)-pbx-c
CALL_MIN ?= 50
CALL_W8T ?= 15
BAN_TGT  ?= full
BAN_MAX  ?= 15
BAN_CALL  = docker exec $(CALL_C) asterisk -x \
	"channel originate PJSIP/milliwatt@auth-b application Wait 3"
SMS_TGT  ?= full
SMS_JOHN  = +12025550160
SMS_EXT   = +15017122661
SMS_REQ   = Body=Hello+out&From=%2B12025550160&To=%2B15017122661
SMS_ITSP  = /usr/share/itsp.php
ROUTE_TGT ?= full
ROUTE_JOHN = +12025550160
ROUTE_JANE = +12025550161
ROUTE_NAT  = 0701234567
ROUTE_INT  = +46701234567
VM_TGT   ?= full
VM_JIM    = +12025550162
VM_MBOX   = jim.doe@example.com
VM_SMTP   = /usr/share/smtp.php
VM_LOG    = /tmp/smtp.log
VM_MIN   ?= 3
VM_SIZE  ?= 4000
VM_W8T   ?= 30
TLS_TGT  ?= full
TLS_EXT   = srtp
AB_TGT   ?= base
AB_CLNT  ?= alpine:3.25
AB_JAIL  ?= 5
PST_TGT  ?= full
PST_VOL  ?= $(TST_NAME)-srv
PST_MARK  = ; test (12) marker
PST_CERT  = /etc/ssl/asterisk/cert.pem
PST_NFT   = /etc/nftables.d/autoban.nft
PST_BAN   = 192.0.2.1
PST_ENV  ?= $(NET_ENV) $(CAP_ENV) -v $(PST_VOL):/srv \
--name $(PBX_NAME) --hostname $(PBX_NAME)
WEB_TGT  ?= full
WEB_DIR   = /usr/share/websms-test
WEB_TO    = +15017122661
WEB_FROM  = +12025550160
WEB_POST  = --data-urlencode dst=$(WEB_FROM) --data-urlencode src=$(WEB_TO) \
	--data-urlencode text=Hi
WEB_ZSIG  = $$b = file_get_contents("/tmp/itsp.body"); \
	echo base64_encode(hash_hmac("sha1", "/v1/sms/send/" . $$b . md5($$b), "secret"));
WEB_ZRES  = {"caller_id":"$(WEB_TO)","caller_did":"$(WEB_FROM)","text":"Hi"}
WEB_ZIN   = echo base64_encode(hash_hmac("sha1", $$argv[1], "secret"));
WEB_ENV  ?= $(NET_ENV) --name $(PBX_NAME) --hostname $(PBX_NAME) \
-e SYSLOG_LEVEL=8 \
-v $(CURDIR)/config/itsp.php:$(SMS_ITSP):ro \
-v $(CURDIR)/config/websms:$(WEB_DIR):ro
ACME_TGT ?= full
ACME_VOL ?= $(TST_NAME)-acme
ACME_HOST = $(PBX_FQDN)
ACME_GEN  = /usr/local/bin/acme-json.sh
ACME_JSON = /acme/acme.json $(ACME_HOST) $(PBX_DOM)
ACME_DIR  = /etc/ssl/acme
ACME_KEY  = /etc/ssl/asterisk/priv_key.pem
ACME_FP   = openssl x509 -noout -fingerprint
ACME_SRV  = openssl s_client -connect localhost:5061 </dev/null 2>/dev/null
ACME_ENV ?= $(NET_ENV) -v $(ACME_VOL):/acme \
-v $(CURDIR)/config/acme-json.sh:$(ACME_GEN):ro
PLT_TGT  ?= full
PLT_LIST ?= amd64 arm64 arm/v7 arm/v6 ppc64le riscv64
PLT_W8T  ?= 180
PLT_MIN  ?= 200
PLT_NAME ?= $(TST_NAME)-plat
ECHO_TGT ?= full
ECHO_EXT ?= 4444
ECHO_MIN ?= 100
ECHO_PCT ?= 50
CALL_SEED = /usr/share/asterisk/config
CALL_ETC  = /etc/asterisk
CALL_CONF = pjsip_transport.conf pjsip_endpoint.conf extensions_local.conf \
	websms.conf minivm.conf
CALL_ENV ?= $(NET_ENV) $(CAP_ENV) \
$(foreach f,$(CALL_CONF),-v $(CURDIR)/config/$(f):$(CALL_SEED)/$(f):ro) \
-v $(CURDIR)/config/itsp.php:$(SMS_ITSP):ro \
-v $(CURDIR)/config/smtp.php:$(VM_SMTP):ro

#
# $(call tst_wait,test-pbx) -> poll until asterisk in test-pbx is fully booted
#
tst_wait = for i in $$(seq $(TST_W8T)); do \
	docker exec $(1) asterisk -x "core waitfullybooted" 2>/dev/null \
	| grep -q "fully booted" && exit 0; sleep 1; done; \
	echo "$(1) not fully booted within $(TST_W8T)s"; exit 1

#
# $(call tst_ready,test-pbx-a test-pbx-b) -> wait until Asterisk in each
# container is fully booted, then reload the PJSIP wizard in each, and qualify
# the trunk of each other container, e.g., pbx-b on test-pbx-a, until it is
# available. A container started before another, e.g., pbx-a before pbx-b,
# cannot resolve its name at startup, so it would neither identify calls from
# it, since Asterisk resolves the host names in remote_hosts only when loading
# the configuration, nor call it, since its contact stays unavailable until the
# next qualify. The touch makes the reload include unchanged files.
#
tst_ready = for c in $(1); do ($(call tst_wait,$$c)) || exit 1; done; \
	for c in $(1); do \
	docker exec $$c sh -c "touch $(CALL_ETC)/pjsip*.conf" \
	&& docker exec $$c asterisk -x "module reload res_pjsip_config_wizard.so" \
	>/dev/null || exit 1; \
	for o in $(1); do t=$${o\#$(TST_NAME)-}; [ $$o = $$c ] && continue; \
	docker exec $$c asterisk -x "pjsip show aor $$t" | grep -q "Contact:  $$t/" \
	|| continue; \
	docker exec $$c asterisk -x "pjsip qualify $$t" >/dev/null; ok=; \
	for i in $$(seq $(CALL_W8T)); do docker exec $$c asterisk -x "pjsip show aor $$t" \
	| grep -q "Contact:  $$t/.* Avail " && { ok=1; break; }; sleep 1; done; \
	[ -n "$$ok" ] || { echo "$$c: trunk $$t not available"; exit 1; }; \
	done; done

#
# $(call web_conf,plain) -> use test/config/websms/plain.conf as websms.conf
# in test-pbx, with @PROXY@ replaced by the address of test-pbx.
# $(call web_resp,{"status":"success"}) -> have the mock ITSP respond with it.
# $(call web_req,body,Body=Hi) -> check the body, uri or auth of the last
# request received by the mock ITSP.
# $(call web_log,text) -> check that the log of test-pbx holds text.
#
web_conf = docker exec $(PBX_NAME) sh -c \
	'sed "s/@PROXY@/$$(hostname -i)/" $(WEB_DIR)/$(1).conf > $(CALL_ETC)/websms.conf'
web_resp = printf '%s' '$(1)' | docker exec -i $(PBX_NAME) sh -c 'cat > /tmp/itsp.resp'
web_req = got=$$(docker exec $(PBX_NAME) cat /tmp/itsp.$(1)); \
	echo "ITSP received $(1): $$got"; [ "$$got" = "$(2)" ]
web_log = docker logs $(PBX_NAME) 2>&1 | grep -qF "$(1)"

#
# $(call acme_subj,pbx.example.com) -> check the subject of the certificate
# served by the TLS transport of test-pbx.
#
acme_subj = docker exec $(PBX_NAME) sh -c '$(ACME_SRV)' | grep -qx "subject=CN=$(1)"

#
# $(call tst_rtp,test-pbx-a,50,0) -> poll test-pbx-a for the RTP statistics
# stored by the test dialplan in the global TEST_RTCP and require at least
# 50 received packets and that received is at least 0 percent of sent.
#
tst_rtp = for i in $$(seq $(CALL_W8T)); do \
	st=$$(docker exec $(1) asterisk -x "dialplan show globals" \
	| sed -n 's/.*TEST_RTCP=//p'); \
	[ -n "$$st" ] && break; sleep 1; done; \
	rx=$$(echo "$$st" | sed -n 's/.*;rxcount=\([0-9]*\).*/\1/p'); \
	tx=$$(echo "$$st" | sed -n 's/.*;txcount=\([0-9]*\).*/\1/p'); \
	rx=$${rx:-0}; tx=$${tx:-0}; \
	echo "$(1) sent $$tx and received $$rx RTP packets (minimum $(2), $(3)% of sent)"; \
	[ $$rx -ge $(2) ] && [ $$((rx * 100)) -ge $$((tx * $(3))) ]

#
# $(call tst_answer,test-pbx-c,+12025550160>jane.doe) -> poll test-pbx-c for
# the caller and called extension stored by the test dialplan in the global
# TEST_ANSWER and require that they are as expected.
#
tst_answer = for i in $$(seq $(CALL_W8T)); do \
	ans=$$(docker exec $(1) asterisk -x "dialplan show globals" \
	| sed -n 's/.*TEST_ANSWER=//p'); \
	[ -n "$$ans" ] && break; sleep 1; done; \
	echo "$(1) answered: $$ans (expected $(2))"; [ "$$ans" = "$(2)" ]

#
# $(call tst_clear,test-pbx-a test-pbx-c) -> clear the globals set by the
# test dialplan, before the next call.
#
tst_clear = for c in $(1); do for v in TEST_ANSWER TEST_RTCP; do \
	docker exec $$c asterisk -x "dialplan set global $$v \"\"" >/dev/null \
	|| exit 1; done; done

#
# $(call tst_ab,blacklist,192.0.2.1 192.0.2.2) -> require that the NFT set
# blacklist of test-pbx-b holds exactly the given addresses.
#
tst_ab = got=$$(docker exec $(CALL_B) autoban list $(1)); \
	echo "$(CALL_B) $(1): $$got (expected $(2))"; [ "$$got" = "$(2)" ]

#
# $(call tst_ping,dropped) -> require that test-pbx-b drops (or accepts) a
# ping from test-pbx-c.
#
tst_ping = (if docker exec $(CALL_C) ping -c 1 -W 1 $(CALL_B) >/dev/null 2>&1; \
	then got=accepted; else got=dropped; fi; \
	echo "$(CALL_B) $$got ping from $(CALL_C) (expected $(1))"; [ "$$got" = "$(1)" ])

NET_SYSP := $(shell command -v nft)

ifdef NET_SYSP
	NET_RULE := nft list ruleset
else
	NET_RULE := iptables -t nat -nvL
endif

variables:
	make -pn | grep -A1 "^# makefile"| grep -v "^#\|^--" | sort | uniq

ps:
	docker ps -a

test-all: $(addprefix test_,1 2 3 4 5 6 7 8 9 10 11 12 13 14)
	${MAKE} test-down

test_%: test-up_% test-wait_% test-logs_% test-autoban_% test-ping_% test-down_%
	

test-up_1: test-up-net
	#
	#
	#
	# test (1) run mini with defaults (is there smoke?)
	#
	#
	docker run -d $(PBX_ENV) $(TST_REPO):$(call bld_tag,mini,$(TST_VER))

test-up_2: test-up-net
	#
	#
	#
	# test (2) run base with defaults (is there smoke?)
	#
	#
	docker run -d $(PBX_ENV) $(TST_REPO):$(call bld_tag,base,$(TST_VER))

test-up_3: test-up-net
	#
	#
	#
	# test (3) run full with defaults (is there smoke?)
	#
	#
	docker run -d $(PBX_ENV) $(TST_REPO):$(call bld_tag,full,$(TST_VER))

test-up_4: test-up-net
	#
	#
	#
	# test (4) run xtra with defaults (is there smoke?)
	#
	#
	docker run -d $(PBX_ENV) $(TST_REPO):$(call bld_tag,xtra,$(TST_VER))

test-up_5: test-up-net
	#
	#
	#
	# test (5) SIP call with audio between two $(CALL_TGT) instances
	#
	#
	docker run -d $(CALL_ENV) --name $(CALL_A) --hostname $(CALL_A) \
	--network-alias pbx-a $(TST_REPO):$(call bld_tag,$(CALL_TGT),$(TST_VER))
	docker run -d $(CALL_ENV) --name $(CALL_B) --hostname $(CALL_B) \
	--network-alias pbx-b $(TST_REPO):$(call bld_tag,$(CALL_TGT),$(TST_VER))

test_5: test-up_5 test-wait_5 test-call_5 test-down_5
	#
	#
	# test (5) success ☺
	#
	#
	#

test-wait_5:
	$(call tst_ready,$(CALL_A) $(CALL_B))

test-up_6: test-up-net
	#
	#
	#
	# test (6) autoban jails repeated failed logins, $(BAN_TGT)
	#
	# autoban should jail pbx-c after repeated failed logins to pbx-b, while
	# pbx-a, the control, can still call pbx-b with audio
	#
	#
	for n in a b c; do \
	docker run -d $(CALL_ENV) --name $(TST_NAME)-pbx-$$n \
	--hostname $(TST_NAME)-pbx-$$n --network-alias pbx-$$n \
	$(TST_REPO):$(call bld_tag,$(BAN_TGT),$(TST_VER)) || exit 1; done

test_6: test-up_6 test-wait_6 test-ban_6 test-call_6 test-down_6
	#
	#
	# test (6) success ☺
	#
	#
	#

test-wait_6:
	$(call tst_ready,$(CALL_A) $(CALL_B) $(CALL_C))

test-ban_6:
	# pbx-b has nobody in jail and rejects the wrong password of pbx-c
	[ -z "$$(docker exec $(CALL_B) autoban list jail)" ]
	docker exec $(CALL_C) asterisk -x "pjsip set history on"
	$(BAN_CALL); sleep 1
	docker exec $(CALL_C) asterisk -x "pjsip show history" \
	| grep -q "401 Unauthorized"
	# pbx-c repeats failed logins until pbx-b jails it
	ip=$$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $(CALL_C)); \
	for i in $$(seq $(BAN_MAX)); do \
	$(BAN_CALL); sleep 0.5; \
	docker exec $(CALL_B) autoban list jail | grep -qw "$$ip" \
	&& { echo "$(CALL_C) ($$ip) jailed after $$((i + 1)) failed logins"; exit 0; }; \
	done; echo "$(CALL_C) ($$ip) not jailed after $$(($(BAN_MAX) + 1)) failed logins"; exit 1
	# pbx-b drops all packets from the jailed pbx-c. Only count responses from
	# pbx-b, since pbx-c also qualifies its trunk pbx-a.
	docker exec $(CALL_C) asterisk -x "pjsip set history clear"
	$(BAN_CALL); sleep 4
	ip=$$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $(CALL_B)); \
	n=$$(docker exec $(CALL_C) asterisk -x "pjsip show history" \
	| grep "<== *$$ip:" | wc -l); \
	echo "$(CALL_C) received $$n SIP responses from $(CALL_B) ($$ip) while jailed"; [ $$n -eq 0 ]

test-call_5 test-call_6:
	#
	# pbx-a calls pbx-b, which answers with a tone. pbx-a hangs up after a few
	# seconds and stores its RTP statistics, which must show received packets.
	# In test (6) pbx-a is the control, which is not jailed.
	#
	docker exec $(CALL_A) asterisk -x \
	"channel originate PJSIP/milliwatt@pbx-b extension s@test_call"
	$(call tst_rtp,$(CALL_A),$(CALL_MIN),0)

test-up_7: test-up-net
	#
	#
	#
	# test (7) WebSMS, incoming and outgoing SMS, $(SMS_TGT)
	#
	# pbx-b is the PBX, whereas pbx-c is both the phone of john.doe
	# and the mock ITSP. The numbers must match those in test/config.
	#
	#
	for n in b c; do \
	docker run -d $(CALL_ENV) --name $(TST_NAME)-pbx-$$n \
	--hostname $(TST_NAME)-pbx-$$n --network-alias pbx-$$n \
	$(TST_REPO):$(call bld_tag,$(SMS_TGT),$(TST_VER)) || exit 1; done

test_7: test-up_7 test-wait_7 test-sms_7 test-down_7
	#
	#
	# test (7) success ☺
	#
	#
	#

test-wait_7:
	$(call tst_ready,$(CALL_B) $(CALL_C))

test-sms_7:
	# pbx-c starts the mock ITSP
	docker exec -d $(CALL_C) php -S 0.0.0.0:8080 $(SMS_ITSP)
	# incoming: the ITSP posts to websmsd on pbx-b, which sends a SIP MESSAGE
	# to the contact of john.doe, pbx-c
	docker exec $(CALL_C) curl -s --data-urlencode To=$(SMS_JOHN) \
	--data-urlencode From=$(SMS_EXT) --data-urlencode "Body=Hello in" \
	http://pbx-b/hook | grep -q "SMS received"
	for i in $$(seq $(CALL_W8T)); do \
	sms=$$(docker exec $(CALL_C) asterisk -x "dialplan show globals" \
	| sed -n 's/.*TEST_SMS=//p'); \
	[ -n "$$sms" ] && break; sleep 1; done; \
	echo "$(CALL_C) received message: $$sms"; \
	echo "$$sms" | grep -qF "$(SMS_EXT)@" && echo "$$sms" | grep -qF "|Hello in"
	# outgoing: john.doe on pbx-c sends a SIP MESSAGE to an external number,
	# which pbx-b posts to the ITSP using websms
	docker exec $(CALL_C) asterisk -x \
	"channel originate Local/s@test_sms_send application Wait 1"
	for i in $$(seq $(CALL_W8T)); do \
	req=$$(docker exec $(CALL_C) cat /tmp/itsp.log 2>/dev/null); \
	[ -n "$$req" ] && break; sleep 1; done; \
	echo "ITSP received request: $$req"; \
	[ "$$req" = "$(SMS_REQ)" ]

test-up_8: test-up-net
	#
	#
	#
	# test (8) PrivateDial call routing, internal, outgoing and incoming calls, $(ROUTE_TGT)
	#
	# pbx-b is the PBX, pbx-c holds the phones of john.doe and jane.doe
	# and pbx-a is the ITSP. The numbers must match those in test/config.
	#
	#
	for n in a b c; do \
	docker run -d $(CALL_ENV) --name $(TST_NAME)-pbx-$$n \
	--hostname $(TST_NAME)-pbx-$$n --network-alias pbx-$$n \
	$(TST_REPO):$(call bld_tag,$(ROUTE_TGT),$(TST_VER)) || exit 1; done

test_8: test-up_8 test-wait_8 test-route_8 test-down_8
	#
	#
	# test (8) success ☺
	#
	#
	#

test-wait_8:
	$(call tst_ready,$(CALL_A) $(CALL_B) $(CALL_C))

test-route_8:
	# internal: john.doe calls jane.doe, whose phone pbx-b dials
	$(call tst_clear,$(CALL_C))
	docker exec $(CALL_C) asterisk -x \
	"channel originate PJSIP/$(ROUTE_JANE)@john-out extension s@test_call"
	$(call tst_answer,$(CALL_C),$(ROUTE_JOHN)>jane.doe)
	$(call tst_rtp,$(CALL_C),$(CALL_MIN),0)
	# outgoing: john.doe calls a national number, which pbx-b prefixes with
	# the country code and dials using the trunk pbx-a
	$(call tst_clear,$(CALL_A) $(CALL_C))
	docker exec $(CALL_C) asterisk -x \
	"channel originate PJSIP/$(ROUTE_NAT)@john-out extension s@test_call"
	$(call tst_answer,$(CALL_A),$(ROUTE_JOHN)>$(ROUTE_INT))
	$(call tst_rtp,$(CALL_C),$(CALL_MIN),0)
	# incoming: the ITSP pbx-a calls john.doe, whose phone pbx-b dials
	$(call tst_clear,$(CALL_A) $(CALL_C))
	docker exec $(CALL_A) asterisk -x \
	"channel originate PJSIP/$(ROUTE_JOHN)@pbx-b extension s@test_call"
	$(call tst_answer,$(CALL_C),anonymous>john.doe)
	$(call tst_rtp,$(CALL_A),$(CALL_MIN),0)

test-up_9: test-up-net
	#
	#
	#
	# test (9) PrivateDial voice mail by email, $(VM_TGT)
	#
	# pbx-a, the ITSP, calls jim.doe on pbx-b, whose phone on pbx-c is busy,
	# so pbx-b records a voice message and emails it to the mock SMTP server
	# on pbx-c. The numbers must match those in test/config.
	#
	#
	for n in a b c; do \
	docker run -d $(CALL_ENV) --name $(TST_NAME)-pbx-$$n \
	--hostname $(TST_NAME)-pbx-$$n --network-alias pbx-$$n \
	$(TST_REPO):$(call bld_tag,$(VM_TGT),$(TST_VER)) || exit 1; done

test_9: test-up_9 test-wait_9 test-voicemail_9 test-down_9
	#
	#
	# test (9) success ☺
	#
	#
	#

test-wait_9:
	$(call tst_ready,$(CALL_A) $(CALL_B) $(CALL_C))

test-voicemail_9:
	# pbx-c starts the mock SMTP server
	docker exec -d $(CALL_C) php $(VM_SMTP)
	# pbx-a calls jim.doe and sends a tone for a while, then hangs up
	docker exec $(CALL_A) asterisk -x \
	"channel originate PJSIP/$(VM_JIM)@pbx-b extension s@test_voicemail"
	# the mail must reach the mailbox, report the duration of the message
	# and have the recording attached
	for i in $$(seq $(VM_W8T)); do \
	docker exec $(CALL_C) grep -q '^--voicemail_.*--' $(VM_LOG) 2>/dev/null \
	&& break; sleep 1; done; \
	mail=$$(docker exec $(CALL_C) cat $(VM_LOG) 2>/dev/null | tr -d '\r'); \
	to=$$(echo "$$mail" | sed -n 's/^To: //p'); \
	dur=$$(echo "$$mail" | sed -n 's/.* left you a \([0-9]*\):\([0-9]*\) long message.*/\1*60+\2/p'); \
	dur=$$(($${dur:-0})); \
	size=$$(echo "$$mail" | sed -n '/^Content-Disposition: attachment/,/^--voicemail_/p' \
	| grep -v '^Content-\|^--voicemail_\|^$$' | base64 -d 2>/dev/null | wc -c); \
	echo "$(CALL_C) received mail to $$to with a $${dur}s message and a $$size byte recording"; \
	echo "$$to" | grep -qF "<$(VM_MBOX)>" && [ $$dur -ge $(VM_MIN) ] && [ $$size -ge $(VM_SIZE) ]
	# pbx-b deletes the recording once mailed
	n=$$(docker exec $(CALL_B) find /var/spool/asterisk/voicemail/example.com -type f | wc -l); \
	echo "$(CALL_B) keeps $$n voice mail files"; [ $$n -eq 0 ]

test-up_10: test-up-net
	#
	#
	#
	# test (10) SIP call using TLS signaling and SDES-SRTP media, $(TLS_TGT)
	#
	# pbx-c calls pbx-b using TLS. Both require SRTP, so the call only has audio
	# if SRTP is negotiated.
	#
	#
	for n in b c; do \
	docker run -d $(CALL_ENV) --name $(TST_NAME)-pbx-$$n \
	--hostname $(TST_NAME)-pbx-$$n --network-alias pbx-$$n \
	$(TST_REPO):$(call bld_tag,$(TLS_TGT),$(TST_VER)) || exit 1; done

test_10: test-up_10 test-wait_10 test-tls_10 test-down_10
	#
	#
	# test (10) success ☺
	#
	#
	#

test-wait_10:
	$(call tst_ready,$(CALL_B) $(CALL_C))

test-tls_10:
	# pbx-b listens for TLS using its self-signed certificate
	docker exec $(CALL_B) sh -c "echo | openssl s_client -connect localhost:5061 2>/dev/null" \
	| grep -q "subject=CN=$(CALL_B)"
	# pbx-c calls pbx-b, which answers with a tone
	docker exec $(CALL_C) asterisk -x "pjsip set history on"
	docker exec $(CALL_C) asterisk -x \
	"channel originate PJSIP/$(TLS_EXT)@tls-b extension s@test_call"
	$(call tst_answer,$(CALL_B),tls-c>$(TLS_EXT))
	$(call tst_rtp,$(CALL_C),$(CALL_MIN),0)
	# The INVITE was sent using TLS, and both the offer and the answer have
	# SRTP media with SDES keys.
	ip=$$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $(CALL_B)); \
	hist() { docker exec $(CALL_C) asterisk -x "pjsip show history entry $$1"; }; \
	inv=$$(docker exec $(CALL_C) asterisk -x "pjsip show history" \
	| grep -E "==> +$$ip:5061 +INVITE " | awk '{print $$1; exit}'); \
	ok=$$(docker exec $(CALL_C) asterisk -x "pjsip show history" \
	| grep -E "<== +$$ip:5061 +SIP/2.0 200 " | awk '{print $$1}' \
	| while read e; do hist $$e | grep -q "^m=audio" && { echo $$e; break; }; done); \
	srtp() { hist $$1 | grep -q "^m=audio [0-9]* RTP/SAVP " && hist $$1 | grep -q "^a=crypto:"; }; \
	echo "$(CALL_C) sent INVITE (entry $${inv:-none}) to $$ip:5061 and received 200 OK (entry $${ok:-none})"; \
	[ -n "$$inv" ] && [ -n "$$ok" ] \
	&& hist $$inv | grep -q "^Via: SIP/2.0/TLS " \
	&& srtp $$inv && srtp $$ok \
	&& echo "both offer and answer have RTP/SAVP and a=crypto"

test-up_11: test-up-net
	#
	#
	#
	# test (11) AutoBan command line and state, $(AB_TGT)
	#
	# autoban adds and deletes addresses in the NFT sets of pbx-b, which drop
	# or accept the packets of the client pbx-c accordingly, and keeps them
	# across a restart. The jail time is $(AB_JAIL)s, see test/config/autoban.conf.
	#
	#
	docker run -d $(NET_ENV) $(CAP_ENV) --name $(CALL_B) --hostname $(CALL_B) \
	-v $(CURDIR)/config/autoban.conf:$(CALL_SEED)/autoban.conf:ro \
	$(TST_REPO):$(call bld_tag,$(AB_TGT),$(TST_VER))
	docker run -d $(NET_ENV) --name $(CALL_C) $(AB_CLNT) sleep 600

test_11: test-up_11 test-wait_11 test-cli_11 test-down_11
	#
	#
	# test (11) success ☺
	#
	#
	#

test-wait_11:
	$(call tst_wait,$(CALL_B))

test-cli_11:
	# the client reaches pbx-b, until its address is blacklisted, unless it is
	# also whitelisted, which takes precedence
	ip=$$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $(CALL_C)); \
	$(call tst_ping,accepted) \
	&& docker exec $(CALL_B) autoban add blacklist = $$ip && $(call tst_ping,dropped) \
	&& docker exec $(CALL_B) autoban add whitelist = $$ip && $(call tst_ping,accepted) \
	&& docker exec $(CALL_B) autoban del all = $$ip && $(call tst_ping,accepted)
	# add and delete addresses, given directly or taken from other sets
	docker exec $(CALL_B) autoban add blacklist = 192.0.2.1 192.0.2.2
	$(call tst_ab,blacklist,192.0.2.1 192.0.2.2)
	docker exec $(CALL_B) autoban add whitelist = blacklist
	$(call tst_ab,whitelist,192.0.2.1 192.0.2.2)
	docker exec $(CALL_B) autoban del blacklist = 192.0.2.1
	$(call tst_ab,blacklist,192.0.2.2)
	docker exec $(CALL_B) autoban del all = 192.0.2.2
	$(call tst_ab,blacklist,)
	$(call tst_ab,whitelist,192.0.2.1)
	# an invalid address is reported and skipped, while valid ones are added
	! docker exec $(CALL_B) autoban add blacklist = 192.0.2.4 192.0.2.999
	$(call tst_ab,blacklist,192.0.2.4)
	docker exec $(CALL_B) autoban del blacklist = 192.0.2.4
	$(call tst_ab,blacklist,)
	# a jailed address is released after the jail time, but stays on parole
	docker exec $(CALL_B) autoban add jail parole = 192.0.2.3
	$(call tst_ab,jail,192.0.2.3)
	docker exec $(CALL_B) autoban show | grep -E "^ *192\.0\.2\.3 +$(AB_JAIL)s +"
	sleep $$(($(AB_JAIL) + 1))
	$(call tst_ab,jail,)
	$(call tst_ab,parole,192.0.2.3)
	# the sets are kept across a restart
	docker restart $(CALL_B) >/dev/null
	$(call tst_wait,$(CALL_B))
	$(call tst_ab,whitelist,192.0.2.1)
	$(call tst_ab,parole,192.0.2.3)
	docker exec $(CALL_B) autoban help | grep -q "USAGE"

test-up_12: test-up-net
	#
	#
	#
	# test (12) persistent storage and environment variables, $(PST_TGT)
	#
	# A container, using the volume $(PST_VOL) at /srv, seeds the configuration
	# and applies the environment variables. The configuration is changed, and
	# the container is replaced by a new one using the volume.
	#
	#
	docker rm -fv $(PBX_NAME) 2>/dev/null || true
	docker volume rm -f $(PST_VOL) >/dev/null 2>&1 || true
	docker volume create $(PST_VOL) >/dev/null
	docker run -d $(PST_ENV) -e SYSLOG_LEVEL=6 -e WEBSMSD_PORT=8080 \
	-e TLS_KEYBITS=3072 -e TLS_CERTDAYS=60 \
	$(TST_REPO):$(call bld_tag,$(PST_TGT),$(TST_VER))

test_12: test-up_12 test-wait_12 test-env_12 test-reuse_12 test-nft_12 test-down_12
	#
	#
	# test (12) success ☺
	#
	#
	#

test-wait_12:
	$(call tst_wait,$(PBX_NAME))

test-env_12:
	# the configuration is seeded, and kept on the volume
	docker logs $(PBX_NAME) 2>&1 | grep -q "Seeding asterisk configuration"
	[ "$$(docker exec $(PBX_NAME) readlink /etc/asterisk)" = "/srv/etc/asterisk" ]
	docker exec $(PBX_NAME) test -s /srv/etc/asterisk/extensions.conf
	# SYSLOG_LEVEL sets the level of syslogd
	docker exec $(PBX_NAME) ps -o args | grep -q "syslogd -nO- -l6 "
	# WEBSMSD_PORT sets the port of websmsd
	docker exec $(PBX_NAME) netstat -ltn | grep -q ":8080 "
	! docker exec $(PBX_NAME) netstat -ltn | grep -q ":80 "
	# TLS_KEYBITS and TLS_CERTDAYS set the key length and the validity of the
	# self-signed certificate
	docker exec $(PBX_NAME) openssl x509 -in $(PST_CERT) -noout -text \
	| grep -q "Public-Key: (3072 bit)"
	docker exec $(PBX_NAME) openssl x509 -in $(PST_CERT) -noout -checkend $$((59 * 86400))
	! docker exec $(PBX_NAME) openssl x509 -in $(PST_CERT) -noout -checkend $$((61 * 86400))
	# change the configuration and the AutoBan state, and note the certificate
	docker exec $(PBX_NAME) autoban add blacklist = $(PST_BAN)
	docker exec $(PBX_NAME) sh -c 'echo "$(PST_MARK)" >> /etc/asterisk/extensions_local.conf'
	docker exec $(PBX_NAME) sh -c 'openssl x509 -in $(PST_CERT) -noout -fingerprint > /srv/test-cert'

test-reuse_12:
	# replace the container by one using the same volume and the defaults,
	# except that websmsd is disabled
	docker rm -f $(PBX_NAME) >/dev/null
	docker run -d $(PST_ENV) -e WEBSMSD_PORT= \
	$(TST_REPO):$(call bld_tag,$(PST_TGT),$(TST_VER))
	$(call tst_wait,$(PBX_NAME))
	# the configuration is not seeded again, so the changes are kept, as is
	# the certificate
	! docker logs $(PBX_NAME) 2>&1 | grep -q "Seeding asterisk configuration"
	docker exec $(PBX_NAME) grep -qxF "$(PST_MARK)" /etc/asterisk/extensions_local.conf
	docker exec $(PBX_NAME) sh -c '[ "$$(openssl x509 -in $(PST_CERT) -noout -fingerprint)" = "$$(cat /srv/test-cert)" ]'
	# the defaults apply: syslogd level 4, and websmsd is disabled
	docker exec $(PBX_NAME) ps -o args | grep -q "syslogd -nO- -l4 "
	docker exec $(PBX_NAME) sv status /etc/service/websmsd | grep -q "^down:"
	# the AutoBan state is restored, so the address is still blacklisted, and
	# the state file holds only the autoban table
	[ "$$(docker exec $(PBX_NAME) autoban list blacklist)" = "$(PST_BAN)" ]
	docker exec $(PBX_NAME) nft list chain ip autoban incoming | grep -q "@blacklist drop"
	[ "$$(docker exec $(PBX_NAME) grep "^table" $(PST_NFT))" = "table ip autoban {" ]
	@echo "$(PBX_NAME) kept its configuration, certificate and AutoBan state on $(PST_VOL)"

test-nft_12:
	# an AutoBan state file saved by earlier versions holds the whole ruleset,
	# including the table docker uses for its DNS, which nft cannot load
	docker exec $(PBX_NAME) sh -c 'nft --stateless list ruleset > $(PST_NFT)'
	docker exec $(PBX_NAME) grep -q "^table ip nat" $(PST_NFT)
	docker rm -f $(PBX_NAME) >/dev/null
	docker run -d $(PST_ENV) $(TST_REPO):$(call bld_tag,$(PST_TGT),$(TST_VER))
	$(call tst_wait,$(PBX_NAME))
	# only the autoban table is loaded from it, so the state is restored
	docker logs $(PBX_NAME) 2>&1 | grep -q "importing only table autoban"
	[ "$$(docker exec $(PBX_NAME) autoban list blacklist)" = "$(PST_BAN)" ]
	docker exec $(PBX_NAME) nft list chain ip autoban incoming | grep -q "@blacklist drop"
	@echo "$(PBX_NAME) restored the AutoBan state from a state file of an earlier version"

test-down_12:
	docker rm -fv $(PBX_NAME) 2>/dev/null || true
	docker volume rm -f $(PST_VOL) >/dev/null 2>&1 || true

test-up_13: test-up-net
	#
	#
	#
	# test (13) WebSMS options, $(WEB_TGT)
	#
	# websms posts SMS to the mock ITSP, running in the same container, and
	# websmsd receives SMS, using the configurations in test/config/websms.
	#
	#
	docker run -d $(WEB_ENV) $(TST_REPO):$(call bld_tag,$(WEB_TGT),$(TST_VER))

test_13: test-up_13 test-wait_13 test-tx_13 test-rx_13 test-down_13
	#
	#
	# test (13) success ☺
	#
	#
	#

test-tx_13:
	docker exec -d $(PBX_NAME) php -S 0.0.0.0:8080 $(SMS_ITSP)
	for i in $$(seq $(CALL_W8T)); do docker exec $(PBX_NAME) \
	curl -so /dev/null http://localhost:8080 && break; sleep 1; done
	# none: no credentials are sent, and no warning is logged
	$(call web_conf,none)
	$(call web_resp,{"status":"success"})
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_req,auth,)
	! $(call web_log,Unknown authorization method)
	# plain: credentials and static fields are added, keys are renamed, the
	# leading + and 00 are removed, and non-BMP characters are replaced by
	# U+FFFD. The response check passes, also for a nested key, and fails.
	$(call web_conf,plain)
	$(call web_resp,{"status":"success"})
	docker exec $(PBX_NAME) websms $(WEB_TO) 00$(WEB_FROM:+%=%) "Hi 😀"
	$(call web_req,uri,/sms)
	$(call web_req,body,api_key=secret&api_user=user&dst=15017122661&src=12025550160&text=Hi+%EF%BF%BD&type=sms&ver=2)
	$(call web_resp,{"data":{"status":"success"}})
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_resp,{"status":"error"})
	! docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_log,return did not match (status = error != success))
	# basic: the index selects the path, the credentials are sent in the
	# Authorization header, and a field is added if there are non-BMP characters
	$(call web_conf,basic)
	$(call web_resp,{"status":"success"})
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) "Hi 😀" 2
	$(call web_req,uri,/sms2)
	$(call web_req,auth,Basic dXNlcjpzZWNyZXQ=)
	$(call web_req,body,Body=Hi+%F0%9F%98%80&From=%2B12025550160&To=%2B15017122661&coding=8)
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi 1
	$(call web_req,uri,/sms1)
	$(call web_req,body,Body=Hi&From=%2B12025550160&To=%2B15017122661)
	# zadarma: the Authorization header holds the user and the signature of
	# the path and the body
	$(call web_conf,zadarma)
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_req,uri,/v1/sms/send/)
	sig=$$(docker exec $(PBX_NAME) php -r '$(WEB_ZSIG)'); \
	$(call web_req,auth,user:$$sig)
	# websms needs 3 or 4 arguments
	! docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM)
	$(call web_log,We did not get exactly 3 or 4 arguments)
	# with no response check, any response with HTTP status 2xx is a success,
	# also one that is not JSON, and other statuses are failures
	$(call web_conf,resp)
	$(call web_resp,OK)
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	docker exec $(PBX_NAME) sh -c 'echo 503 > /tmp/itsp.code'
	! docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	docker exec $(PBX_NAME) rm /tmp/itsp.code
	$(call web_log,but got HTTP status (503))
	# a response that is not JSON fails a key=value check
	$(call web_conf,plain)
	! docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_log,return is not JSON)
	# a pattern is matched against the response
	$(call web_conf,pattern)
	docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_resp,NOK)
	! docker exec $(PBX_NAME) websms $(WEB_TO) $(WEB_FROM) Hi
	$(call web_log,return did not match (/^OK/))

test-rx_13:
	# with no [astqueue] section, echo requests are answered and SMS are
	# queued to the contexts of PrivateDial
	$(call web_conf,noqueue)
	[ "$$(docker exec $(PBX_NAME) curl -s 'http://localhost/hook?echo=abc123')" = "abc123" ]
	[ "$$(docker exec $(PBX_NAME) curl -s --data-urlencode To=$(WEB_FROM) \
	--data-urlencode From=$(WEB_TO) --data-urlencode Body=Hi http://localhost/hook)" = "ack" ]
	for i in $$(seq $(CALL_W8T)); do \
	$(call web_log,Call completed to Local/$(WEB_FROM)@dp_entry_answer) && exit 0; \
	sleep 1; done; exit 1
	# a configuration that cannot be parsed is reported, and the request answered
	$(call web_conf,syntax)
	[ "$$(docker exec $(PBX_NAME) curl -s -o /dev/null -w '%{http_code}' \
	'http://localhost/hook?echo=abc123')" = "200" ]
	$(call web_log,Unable to parse (/etc/asterisk/websms.conf))
	# zadarma: requests with a valid signature are accepted, others refused,
	# while echo requests, which have no signature, are answered
	$(call web_conf,zadarma-in)
	sig=$$(docker exec $(PBX_NAME) php -r '$(WEB_ZIN)' '$(WEB_ZRES)'); \
	[ "$$(docker exec $(PBX_NAME) curl -s -H "Signature: $$sig" \
	--data-urlencode 'result=$(WEB_ZRES)' http://localhost/hook)" = "ack" ]
	[ -z "$$(docker exec $(PBX_NAME) curl -s -H 'Signature: d3Jvbmc=' \
	--data-urlencode 'result=$(WEB_ZRES)' http://localhost/hook)" ]
	$(call web_log,wrong Signature)
	[ -z "$$(docker exec $(PBX_NAME) curl -s \
	--data-urlencode 'result=$(WEB_ZRES)' http://localhost/hook)" ]
	$(call web_log,result or Signature is missing)
	[ "$$(docker exec $(PBX_NAME) curl -s 'http://localhost/hook?zd_echo=abc123')" = "abc123" ]
	# the path selects the acknowledgement, and an unknown path is refused
	$(call web_conf,websmsd)
	[ "$$(docker exec $(PBX_NAME) curl -s $(WEB_POST) http://localhost/hook/1)" = "ack 1" ]
	$(call web_log,to ($(WEB_FROM)) from ($(WEB_TO)))
	[ "$$(docker exec $(PBX_NAME) curl -s $(WEB_POST) http://localhost/hook/two)" = "ack 2" ]
	[ -z "$$(docker exec $(PBX_NAME) curl -s $(WEB_POST) http://localhost/hook/3)" ]
	$(call web_log,REQUEST_URI (/hook/3) is NOT allowed)
	# fields can be JSON encoded
	[ "$$(docker exec $(PBX_NAME) curl -s --data-urlencode \
	'result={"dst":"$(WEB_FROM)","src":"$(WEB_TO)","text":"Hi"}' \
	http://localhost/hook/1)" = "ack 1" ]
	# a request missing fields or with no fields is not acknowledged
	[ -z "$$(docker exec $(PBX_NAME) curl -s -d text=Hi http://localhost/hook/1)" ]
	$(call web_log,Did not get all required POST data)
	[ -z "$$(docker exec $(PBX_NAME) curl -s http://localhost/hook/1)" ]
	$(call web_log,No POST header data)
	# behind a proxy, the address in the proxy header must be listed
	ip=$$(docker exec $(PBX_NAME) hostname -i); \
	[ -z "$$(docker exec $(PBX_NAME) curl -s $(WEB_POST) http://$$ip/hook/1)" ] && \
	[ "$$(docker exec $(PBX_NAME) curl -s -H 'X-Forwarded-For: 192.0.2.7' \
	$(WEB_POST) http://$$ip/hook/1)" = "ack 1" ] && \
	[ -z "$$(docker exec $(PBX_NAME) curl -s -H 'X-Forwarded-For: 198.51.100.1' \
	$(WEB_POST) http://$$ip/hook/1)" ]
	$(call web_log,but there is no header (HTTP_X_FORWARDED_FOR))
	$(call web_log,REMOTE_ADDR (198.51.100.1) is NOT allowed)
	# echo requests are answered on the listed path, but not on others
	$(call web_conf,echo)
	[ "$$(docker exec $(PBX_NAME) curl -s 'http://localhost/hook?echo=abc123')" = "abc123" ]
	[ -z "$$(docker exec $(PBX_NAME) curl -s 'http://localhost/other?echo=abc123')" ]

test-up_14: test-up-net
	#
	#
	#
	# test (14) ACME certificates, $(ACME_TGT)
	#
	# An acme.json file, holding self-signed certificates for the host and the
	# domain, is placed on the volume $(ACME_VOL) at /acme. Containers with
	# different host names use the matching certificate.
	#
	#
	docker rm -fv $(PBX_NAME) 2>/dev/null || true
	docker volume rm -f $(ACME_VOL) >/dev/null 2>&1 || true
	docker volume create $(ACME_VOL) >/dev/null
	docker run --rm $(ACME_ENV) --entrypoint sh \
	$(TST_REPO):$(call bld_tag,$(ACME_TGT),$(TST_VER)) $(ACME_GEN) $(ACME_JSON)
	docker run -d $(ACME_ENV) --name $(PBX_NAME) --hostname $(ACME_HOST) \
	$(TST_REPO):$(call bld_tag,$(ACME_TGT),$(TST_VER))

test_14: test-up_14 test-wait_14 test-host_14 test-renew_14 test-domain_14 \
	test-self_14 test-down_14
	#
	#
	# test (14) success ☺
	#
	#
	#

test-host_14:
	# the certificates are extracted, and the one of the host is used by TLS
	docker exec $(PBX_NAME) test -s $(ACME_DIR)/private/letsencrypt.key
	[ "$$(docker exec $(PBX_NAME) readlink $(PST_CERT))" = "$(ACME_DIR)/certs/$(ACME_HOST).crt" ]
	[ "$$(docker exec $(PBX_NAME) readlink $(ACME_KEY))" = "$(ACME_DIR)/private/$(ACME_HOST).key" ]
	$(call acme_subj,$(ACME_HOST))

test-renew_14:
	# when acme.json changes, the certificates are extracted again and
	# Asterisk is restarted, by ACME_POSTHOOK, so that TLS uses the new one
	old=$$(docker exec $(PBX_NAME) $(ACME_FP) -in $(PST_CERT)); \
	pid=$$(docker exec $(PBX_NAME) pidof asterisk); \
	docker exec $(PBX_NAME) sh $(ACME_GEN) $(ACME_JSON) || exit 1; \
	for i in $$(seq $(CALL_W8T)); do \
	new=$$(docker exec $(PBX_NAME) $(ACME_FP) -in $(PST_CERT)); \
	npid=$$(docker exec $(PBX_NAME) pidof asterisk); \
	[ "$$new" != "$$old" ] && [ -n "$$npid" ] && [ "$$npid" != "$$pid" ] && break; \
	sleep 1; done; \
	echo "certificate $$old -> $$new, asterisk pid $$pid -> $$npid"; \
	[ "$$new" != "$$old" ] && [ "$$npid" != "$$pid" ]
	$(call tst_wait,$(PBX_NAME))
	[ "$$(docker exec $(PBX_NAME) sh -c '$(ACME_SRV) | $(ACME_FP)')" \
	= "$$(docker exec $(PBX_NAME) $(ACME_FP) -in $(PST_CERT))" ]

test-domain_14:
	# with no certificate for the host, the one of the domain is used
	docker rm -f $(PBX_NAME) >/dev/null
	docker run -d $(ACME_ENV) --name $(PBX_NAME) --hostname sip.$(PBX_DOM) \
	$(TST_REPO):$(call bld_tag,$(ACME_TGT),$(TST_VER))
	$(call tst_wait,$(PBX_NAME))
	[ "$$(docker exec $(PBX_NAME) readlink $(PST_CERT))" = "$(ACME_DIR)/certs/$(PBX_DOM).crt" ]
	$(call acme_subj,$(PBX_DOM))

test-self_14:
	# with no certificate for the host or the domain, a self-signed one is used
	docker rm -f $(PBX_NAME) >/dev/null
	docker run -d $(ACME_ENV) --name $(PBX_NAME) --hostname sip.example.org \
	$(TST_REPO):$(call bld_tag,$(ACME_TGT),$(TST_VER))
	$(call tst_wait,$(PBX_NAME))
	! docker exec $(PBX_NAME) test -L $(PST_CERT)
	$(call acme_subj,sip.example.org)

test-down_14:
	docker rm -fv $(PBX_NAME) 2>/dev/null || true
	docker volume rm -f $(ACME_VOL) >/dev/null 2>&1 || true

test-up_15: test-up-net
	#
	#
	#
	# test (15) SIP echo call to sip:$(ECHO_EXT)@sip2sip.info from $(ECHO_TGT)
	#
	# needs internet access and is not part of test-all
	#
	#
	docker run -d $(CALL_ENV) --name $(CALL_A) --hostname $(CALL_A) \
	$(TST_REPO):$(call bld_tag,$(ECHO_TGT),$(TST_VER))

test_15: test-up_15 test-wait_15 test-call_15 test-down_15
	#
	#
	# test (15) success ☺
	#
	#
	#

test-wait_15:
	$(call tst_wait,$(CALL_A))

test-call_15:
	#
	# pbx-a calls the echo service with a tone. The echoed packets must be
	# received and be about as many as those sent.
	#
	docker exec $(CALL_A) asterisk -x \
	"channel originate PJSIP/$(ECHO_EXT)@sip2sip extension s@test_echo"
	$(call tst_rtp,$(CALL_A),$(ECHO_MIN),$(ECHO_PCT))

test-down_5 test-down_6 test-down_7 test-down_8 test-down_9 test-down_10 test-down_11 test-down_15:
	docker rm -fv $(CALL_A) $(CALL_B) $(CALL_C) 2>/dev/null || true

test-plats:
	#
	#
	#
	# test (plats)
	#
	# For each platform in PLT_LIST, start the $(PLT_TGT) image of that
	# platform, which must already exist locally, e.g., built by make build-plats.
	# Checks that it is of the right architecture, that Asterisk boots and loads at
	# least PLT_MIN modules, that AutoBan sets up its nftables table and that the
	# G.729 codec is included on amd64 only. Other platforms than the host's run
	# using QEMU emulation, so booting is slower, see PLT_W8T. The emulation does
	# not support the netlink sockets used by nft, so AutoBan cannot set up its
	# table there, and that is checked on the host's platform only. Under QEMU 8.2
	# emulation of s390x, Asterisk never boots and keeps a CPU busy, so s390x is not
	# in PLT_LIST by default. To test it anyway: make test-plats PLT_LIST=s390x.
	#
	#
	for p in $(PLT_LIST); do \
	case $$p in amd64) a=x86_64;; arm64) a=aarch64;; arm/v7) a=armv7;; \
	arm/v6) a=armhf;; *) a=$$p;; esac; \
	echo "# platform linux/$$p ($$a)"; \
	docker rm -f $(PLT_NAME) >/dev/null 2>&1; \
	docker run -d --pull never --platform linux/$$p $(CAP_ENV) --name $(PLT_NAME) \
	$(TST_REPO):$(call bld_tag,$(PLT_TGT),$(TST_VER)) >/dev/null || exit 1; \
	ok=; t0=$$(date +%s); while [ $$(( $$(date +%s) - t0 )) -lt $(PLT_W8T) ]; do \
	docker exec $(PLT_NAME) timeout 10 asterisk -x "core waitfullybooted" 2>/dev/null \
	| grep -q "fully booted" && { ok=$$(( $$(date +%s) - t0 )); break; }; \
	sleep 1; done; \
	got=$$(docker exec $(PLT_NAME) apk --print-arch); \
	mods=$$(docker exec $(PLT_NAME) timeout 10 asterisk -x "module show" | sed -n 's/^\([0-9]*\) modules loaded/\1/p'); \
	g729=$$(docker exec $(PLT_NAME) timeout 10 asterisk -x "module show like codec_g729" | grep -c "^codec_g729"); \
	nft=$$(docker exec $(PLT_NAME) nft list table ip autoban >/dev/null 2>&1 && echo yes || echo no); \
	emu=; [ "$$p" = "$$(docker version -f '{{.Server.Arch}}')" ] || emu=" (emulated, not checked)"; \
	docker rm -f $(PLT_NAME) >/dev/null; \
	echo "linux/$$p: arch $$got, booted after $${ok:-more than $(PLT_W8T)}s, $${mods:-0} modules, g729 $$g729, autoban table $$nft$$emu"; \
	[ -n "$$ok" ] && [ "$$got" = "$$a" ] && [ "$${mods:-0}" -ge $(PLT_MIN) ] || exit 1; \
	[ -n "$$emu" ] || [ "$$nft" = yes ] || exit 1; \
	case $$p in amd64) [ "$$g729" = 1 ];; *) [ "$$g729" = 0 ];; esac || exit 1; \
	done
	#
	#
	# test (plats) success ☺
	#
	#
	#

test-ping_%: test-version_%
	#
	#
	# test ($*) success ☺
	#
	#
	#

test-version_%:
	docker exec $(PBX_NAME) asterisk -x "pjsip show version" | grep PJPROJECT

test-autoban_%:
	case $* in [2-4]) docker exec $(PBX_NAME) autoban;; esac

test-logs_%:
	docker container logs $(PBX_NAME) | grep 'docker-entrypoint.sh' || true

test-wait_%:
	$(call tst_wait,$(PBX_NAME))

test-up-net:
	docker network create $(NET_NAME) 2>/dev/null || true

test-down: test-down_0 test-down_5 test-down_12 test-down_14 test-down-plats test-down-net

test-down_%:
	docker rm -fv $(PBX_NAME) 2>/dev/null || true

test-down-plats:
	docker rm -fv $(PLT_NAME) 2>/dev/null || true

test-down-net:
	docker network rm $(NET_NAME) 2>/dev/null || true

$(addprefix test-,diff env htop logs sh sv):
	${MAKE} $(patsubst test-%,pbx-%,$@)

$(addsuffix -sh,$(CNT_LIST)):
	docker exec -it $(patsubst %-sh,$(TST_NAME)-%,$@) sh -c 'exec $$(getent passwd root | sed "s/.*://g")'

$(addsuffix -cli,$(CNT_LIST)):
	docker exec -it $(patsubst %-cli,$(TST_NAME)-%,$@) $(PBX_CMD)

$(addsuffix -env,$(CNT_LIST)):
	docker exec $(patsubst %-env,$(TST_NAME)-%,$@) env

$(addsuffix -logs,$(CNT_LIST)):
	docker container logs $(patsubst %-logs,$(TST_NAME)-%,$@)

$(addsuffix -diff,$(CNT_LIST)):
	docker container diff $(patsubst %-diff,$(TST_NAME)-%,$@)

$(addsuffix -tools,$(CNT_LIST)):
	docker exec $(patsubst %-tools,$(TST_NAME)-%,$@) \
	apk --no-cache --update add \
	nano less lsof htop openldap-clients bind-tools iputils strace util-linux \
	pulseaudio-utils alsa-utils mariadb-client

$(addsuffix -htop,$(CNT_LIST)):
	docker exec -it $(patsubst %-htop,$(TST_NAME)-%,$@) htop

$(addsuffix -sv,$(CNT_LIST)):
	docker exec $(patsubst %-sv,$(TST_NAME)-%,$@) sh -c 'sv status $$SVDIR/*'

$(addsuffix -nsrule,$(CNT_LIST)):
	sudo nsenter -n -t $(call dkr_cnt_pid,$(patsubst %-nsrule,$(TST_NAME)-%,$@)) $(NET_RULE)

$(addsuffix -nsss,$(CNT_LIST)):
	sudo nsenter -n -t $(call dkr_cnt_pid,$(patsubst %-nsss,$(TST_NAME)-%,$@)) ss -utnlp
