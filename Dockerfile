
FROM ghcr.io/sdr-enthusiasts/docker-baseimage:base

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Now install all the packages and perform basic config:
RUN set -x && \
# define packages needed for installation and general management of the container:
    TEMP_PACKAGES=() && \
    KEPT_PACKAGES=() && \
#
# define packages needed for noisecapt:
    # JQ for JSON interpretation; lighttpd to present a website; alsa-utils to enable audio capture from soundcard
    # sox to create spectrograms and get the RMS audio levels; lame to encode in MP3
    # ffmpeg to capture audio from an RTSP stream when PF_RTSP_URL is set
    KEPT_PACKAGES+=(jq) && \
    KEPT_PACKAGES+=(lighttpd) && \
    KEPT_PACKAGES+=(alsa-utils) && \
    KEPT_PACKAGES+=(sox) && \
    KEPT_PACKAGES+=(lame) && \
    KEPT_PACKAGES+=(ffmpeg) && \
#
# Install all these packages:
    apt-get update && \
    apt-get install -o APT::Autoremove::RecommendsImportant=0 -o APT::Autoremove::SuggestsImportant=0 -o Dpkg::Options::="--force-confold" --force-yes -y --no-install-recommends  --no-install-suggests\
        ${KEPT_PACKAGES[@]} \
        ${TEMP_PACKAGES[@]} \
        && \
#
# Do some other stuff
    echo "alias dir=\"ls -alsvh\"" >> /root/.bashrc && \
# Clean up
    if (( ${#TEMP_PACKAGES[*]} > 0 )); then apt-get remove -y ${TEMP_PACKAGES[@]}; fi && \
    apt-get autoremove -o APT::Autoremove::RecommendsImportant=0 -o APT::Autoremove::SuggestsImportant=0 -y && \
    apt-get clean -y && \
    rm -rf /tmp/* /var/lib/apt/lists/*
    # following lines commented out for development purposes
    # rm -rf /git/*

# Last, copy ROOTFS into place and install the lighttpd Mod:
COPY rootfs/ /

# The GitHub file push API cannot set the executable bit, so tooling pushes
# can land noisecapt.sh as mode 644 (git commit 74798e9), which made the s6
# overlay fail to start the service ('Permission denied' crash loop).
# COPY preserves the mode recorded in git, so force the bit at build time.
RUN chmod a+x /usr/share/noisecapt/noisecapt.sh

ENTRYPOINT [ "/init" ]

EXPOSE 80
