# check=skip=SecretsUsedInArgOrEnv
ARG PLATFORM=linux/amd64
ARG G10K_VERSION=0.12.0

# Build g10k from source rather than installing the release binary, so
# it gets the Go fixes in each golang image update instead of waiting
# for a g10k release. go install verifies the module against the Go
# checksum database.
FROM --platform=$PLATFORM golang:alpine@sha256:5f45016684b61f62471a0fb44e9f5db16a4583df2cd2897c8e601123415c124d AS build

ARG G10K_VERSION

ENV \
        CGO_ENABLED=0 \
        GOBIN=/out

RUN \
    echo "**** build g10k ****" && \
        go install -trimpath \
           -ldflags "-s -w -X main.buildversion=${G10K_VERSION}" \
           "github.com/voxpupuli/g10k/cmd/g10k@v${G10K_VERSION}"

FROM --platform=$PLATFORM ghcr.io/jchonig/webhook

ARG G10K_VERSION

ENV \
        G10K_VERSION=${G10K_VERSION} \
        G10K_TIMEOUT=60 \
        HOOK_SECRET= \
        HOOK_COMMAND=/usr/local/lib/push-to-g10k \
        HOOK_ARGS="-hooks /etc/webhook/githook.yaml.tmpl -template -verbose" \
        PUPPET_SERVER= \
        PRUNE_ENVIRONMENTS=dry-run \
	TZ=UTC

WORKDIR /tmp

COPY --from=build /out/g10k /usr/local/bin/g10k

COPY --chmod=u=rwX,go=rX root /

EXPOSE 9000

VOLUME [ "/etc/puppetlabs/code" ]
