# Makefile
#
# build
#

-include    *.mk

BLD_ARG  ?= --build-arg DIST=alpine --build-arg REL=3.25 --build-arg PHP_VER=php85
BLD_PLAT ?= linux/amd64
BLD_PLATS?= linux/amd64,linux/arm64,linux/arm/v7,linux/arm/v6,linux/ppc64le,linux/riscv64,linux/s390x
BLD_ARC  ?= --platform=$(BLD_PLAT)
BLD_REPO ?= mlan/asterisk
BLD_VER  ?= latest
BLD_TGT  ?= full
BLD_TGTS ?= mini base full xtra
BLD_CMT  ?= HEAD
BLD_CVER ?= ast220
BLD_CURL ?= http://asterisk.hosting.lv/bin
BLD_CCPU ?= x86_64-core2
BLD_CBIN ?= $(foreach c,g723 g729,$(foreach p,$(BLD_CCPU),\
	sub/codecs/download/codec_$(c)-$(BLD_CVER)-gcc4-glibc-$(p).so))
BLD_DNLD ?= curl -f -o
BLD_KIT  ?= DOCKER_BUILDKIT=1
comma    := ,

TST_REPO ?= $(BLD_REPO)
TST_VER  ?= $(BLD_VER)
TST_ENV  ?= -C test
TST_TGTE ?= $(addprefix test-,all diff down env htop logs plats sh sv)
TST_INDX ?= 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15
TST_TGTI ?= $(addprefix test_,$(TST_INDX)) $(addprefix test-up_,$(TST_INDX))

export TST_REPO TST_VER

push:
	#
	# PLEASE REVIEW THESE IMAGES WHICH ARE ABOUT TO BE PUSHED TO THE REGISTRY
	#
	@docker image ls $(BLD_REPO)
	#
	# ARE YOU SURE YOU WANT TO PUSH THESE IMAGES TO THE REGISTRY? [yN]
	@read input; [ "$${input}" = "y" ]
	docker push --all-tags $(BLD_REPO)

build-all: $(addprefix build_,$(BLD_TGTS))

build: build_$(BLD_TGT)

build-plats: check-plats
	$(MAKE) build-all BLD_PLAT=$(BLD_PLATS)

#
# Check that the builder supports all platforms in BLD_PLATS, that is, that
# QEMU emulation is registered for the ones other than the host's.
#
check-plats:
	@plats=$$(docker buildx inspect $$(docker context show) | sed -n 's/^Platforms: *//p' | tr -d ' '); \
	miss=; for p in $(subst $(comma), ,$(BLD_PLATS)); do \
	case ",$$plats," in *,$$p,*) ;; *) miss="$$miss $$p";; esac; done; \
	[ -z "$$miss" ] || { echo "The builder does not support:$$miss"; \
	echo "Register QEMU emulation, see Multi-platform build in README.md."; exit 1; }

build_%: pre_build
	$(BLD_KIT) docker build $(BLD_ARC) $(BLD_ARG) \
	--build-arg CODEC_VER=$(BLD_CVER) --target $* \
	$(addprefix --tag $(BLD_REPO):,$(call bld_tags,$*,$(BLD_VER))) .

pre_build: Dockerfile pre_autoban pre_codecs
	

pre_autoban: sub/autoban/php/ami.class.inc
	

pre_codecs: $(BLD_CBIN)


sub/autoban/php/ami.class.inc: submodule
	mkdir -p $(@D)
	cp --remove-destination sub/module/phpami/src/Ami.php $@

submodule:
	git submodule update --init --recursive

#
# Download a codec binary and verify it against the published MD5SUM.
# The Dockerfile selects which of them to use for each target platform.
#
sub/codecs/download/%.so:
	mkdir -p $(@D)
	$(BLD_DNLD) $@ $(BLD_CURL)/$*.so
	curl -fs $(BLD_CURL)/MD5SUM | grep " $*.so$$" | (cd $(@D) && md5sum -c -) \
	|| (rm -f $@; false)
	chmod 0755 $@

#
# Register QEMU emulators, needed to build for other platforms than the
# host's. This changes a kernel setting on the host and needs --privileged.
#
binfmt:
	docker run --privileged --rm tonistiigi/binfmt --install all

variables:
	make -pn | grep -A1 "^# makefile"| grep -v "^#\|^--" | sort | uniq

ps:
	docker ps -a

prune:
	docker image prune -f

clean:
	docker images --all --filter reference=$(BLD_REPO) --format '{{.Repository}}:{{.Tag}}' | uniq | xargs docker rmi || true

$(TST_TGTE):
	${MAKE} $(TST_ENV) $@

$(TST_TGTI):
	${MAKE} $(TST_ENV) $@
