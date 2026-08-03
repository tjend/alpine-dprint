# hadolint ignore=DL3007 # we explicitly want alpine:latest
FROM docker.io/alpine:latest

ARG DPRINT_VERSION=0.55.2

# hadolint global ignore=DL4006 # bug, see https://github.com/hadolint/hadolint/issues/806
RUN <<EOF
  # ensure script errors fail hard and fast on error + display command being run
  set -eoux pipefail

  CPU_ARCH=$(uname -m)
  wget -q -O - "https://github.com/dprint/dprint/releases/download/${DPRINT_VERSION}/dprint-${CPU_ARCH}-unknown-linux-musl.zip" | unzip -d /usr/local/bin/ -
  chmod 755 /usr/local/bin/dprint

  # init adds the exec process plugin for unknown reasons (doesn't happen when run interactively)
  #dprint init --global --yes

  # create empty config file
  DEST_DIR="/root/.config/dprint"
  CONFIG_FILE="dprint.jsonc"
  mkdir -p "${DEST_DIR}"
  touch "${DEST_DIR}/${CONFIG_FILE}"

  # install remote plugins
  dprint add --global dockerfile g-plane/pretty_yaml

  # convert remote plugins to local plugins
  URLS=$(grep -o "https://plugins\.dprint\.dev.*\.wasm" "${DEST_DIR}/${CONFIG_FILE}")
  for URL in ${URLS}; do
    WASM_FILE=$(basename "${URL}")
    wget -q -O "${DEST_DIR}/${WASM_FILE}" "${URL}"
    sed -i "s#${URL}#${DEST_DIR}/${WASM_FILE}#" "${DEST_DIR}/${CONFIG_FILE}"
  done

  # basic test
  dprint --help
EOF

ENTRYPOINT ["/usr/local/bin/dprint"]
CMD ["--help"]
