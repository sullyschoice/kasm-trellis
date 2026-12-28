# Kasm base image tag. Images built on 1.20+ bases do not run on Kasm 1.19 and older.
#   1.19.0-rolling-daily -> Kasm 1.19 and older (default)
#   develop              -> Kasm 1.20 (until a 1.20 rolling base tag is published)
ARG BASE_TAG=1.19.0-rolling-daily

# ---- Build stage: compiles the CUDA extensions, so the CUDA toolkit isn't in the final image ----
FROM nvidia/cuda:12.8.1-devel-ubuntu24.04 AS builder
COPY --from=ghcr.io/astral-sh/uv:0.9 /uv /usr/local/bin/uv
COPY ./src/trellis/build/build_trellis.sh /build/
RUN bash /build/build_trellis.sh packages
# GPU generations to compile for, e.g. "8.9" for only the RTX 40 series. Empty means all supported.
ARG CUDA_ARCHS=
RUN CUDA_ARCHS="${CUDA_ARCHS}" bash /build/build_trellis.sh extensions
COPY ./src/trellis/build/check_extensions.py /build/
RUN bash /build/build_trellis.sh finish

# ---- Kasm image ----
FROM kasmweb/core-ubuntu-noble:${BASE_TAG}
USER root

ENV HOME=/home/kasm-default-profile
ENV STARTUPDIR=/dockerstartup
ENV INST_SCRIPTS=$STARTUPDIR/install
WORKDIR $HOME

######### Customize Container Here ###########

COPY ./src/trellis/install $INST_SCRIPTS/trellis/
RUN bash $INST_SCRIPTS/trellis/install_chrome.sh
RUN bash $INST_SCRIPTS/trellis/install_trellis.sh && rm -rf $INST_SCRIPTS/trellis/

COPY --from=builder --chown=1000:1000 /opt/python /opt/python
COPY --from=builder --chown=1000:1000 /opt/trellis /opt/trellis
COPY --from=builder --chown=1000:1000 /root/.flex_gemm $HOME/.flex_gemm
COPY --chown=1000:1000 --chmod=755 ./src/trellis/app/ /opt/trellis/

COPY ./src/trellis/scripts/custom_startup.sh $STARTUPDIR/custom_startup.sh
RUN chmod +x $STARTUPDIR/custom_startup.sh

######### End Customizations ###########

RUN chown 1000:0 $HOME
RUN $STARTUPDIR/set_user_permission.sh $HOME

ENV HOME=/home/kasm-user
WORKDIR $HOME
RUN mkdir -p $HOME && chown -R 1000:0 $HOME

USER 1000
