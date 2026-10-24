FROM docker.m.daocloud.io/library/ubuntu@sha256:829f6df217bcbae2b371026e81711d1a787c61b2967ad09d015063663ebafbf7 AS build
ARG SOURCE_REVISION
ARG INPUTS_SHA256
LABEL org.opencontainers.image.title="HiSilicon CPU build environment" \
      org.opencontainers.image.source="https://github.com/lbb-seu/hisi_linux_dev" \
      org.opencontainers.image.revision=$SOURCE_REVISION \
      io.hisi.inputs.sha256=$INPUTS_SHA256 \
      io.hisi.target="build"
COPY locks/apt-debs.sha256 /opt/hisi/environment/apt-debs.sha256
RUN --mount=type=bind,from=private_inputs,source=debs,target=/materials/debs \
    cd /materials/debs && \
    test "$(find . -mindepth 1 -maxdepth 1 | wc -l)" -eq "$(wc -l < /opt/hisi/environment/apt-debs.sha256)" && \
    sha256sum -c /opt/hisi/environment/apt-debs.sha256 && \
    cd / && DEBIAN_FRONTEND=noninteractive apt-get --no-install-recommends -y install /materials/debs/*.deb && \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*
COPY installers.yaml locks/apt-packages.json SOURCE.json /opt/hisi/environment/
COPY scripts/install-vendor.py /opt/hisi/environment/install-vendor.py
RUN --mount=type=bind,from=private_inputs,source=vendor,target=/materials \
    python3 /opt/hisi/environment/install-vendor.py
ENV PATH="/opt/linux/x86-arm/arm-v01c02-linux-musleabi-gcc/bin:${PATH}" \
    HISI_SDK_ROOT="/opt/hisi/sdk/1.0.2.1" \
    LC_ALL="C" TZ="UTC"
COPY tests/toolchain /opt/hisi/tests/toolchain
WORKDIR /work
CMD ["bash"]


FROM build AS quant
ARG QUANT_SOURCE_REVISION
ARG QUANT_INPUTS_SHA256
LABEL org.opencontainers.image.title="HiSilicon quantization environment" \
      org.opencontainers.image.source="https://github.com/lbb-seu/hisi_linux_dev" \
      org.opencontainers.image.revision=$QUANT_SOURCE_REVISION \
      io.hisi.target="quant" \
      io.hisi.quant.inputs.sha256=$QUANT_INPUTS_SHA256
COPY quant /opt/hisi/quant
COPY tests/quant /opt/hisi/tests/quant
RUN --mount=type=bind,from=quant_inputs,source=.,target=/materials \
    bash /opt/hisi/quant/install-quant.sh /materials
ENV QUANT_ENV=/opt/conda/envs/haisi-quant \
    CANN_ROOT=/opt/quant \
    PATH="/opt/conda/envs/haisi-quant/bin:/opt/quant/cann-atc/atc/bin:${PATH}" \
    LD_LIBRARY_PATH="/opt/quant/cann-atc/atc/lib64:/opt/quant/cann-atc/atc/third_party_lib:/opt/quant/cann-toolkit/toolkit/lib64:/opt/quant/cann-acllib/acllib/lib64:${LD_LIBRARY_PATH}"
CMD ["bash"]
