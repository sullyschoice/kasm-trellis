# Kasm TRELLIS.2
TRELLIS.2 (https://github.com/microsoft/TRELLIS.2) is Microsoft's open-source model that turns a single image into a textured 3D model you can export as GLB. Packaged for Kasm Workspaces (https://kasmweb.com)

Load this image into Kasm Workspaces by adding the Sully's Choice Kasm Workspace Registry: https://sullyschoice.github.io/kasm-registry/

## Requirements
- An NVIDIA GPU with at least 24 GB of memory (RTX 30 series or newer)
- At least 4 CPU cores and 24 GB of memory for the workspace, which the registry entry sets by default
- About 20 GB of space in the user's profile for the models. Use a persistent profile, or they are downloaded again in every session.
- A free Hugging Face account

## First start
TRELLIS.2 uses two models that each user has to request with their own Hugging Face account. The workspace opens these pages and asks for a token:
1. Request access to https://huggingface.co/facebook/dinov3-vitl16-pretrain-lvd1689m (approved by Meta, which can take a while)
2. Accept the terms of https://huggingface.co/briaai/RMBG-2.0 (non-commercial use)
3. Create a token with read access at https://huggingface.co/settings/tokens

The token is saved only in the user's Kasm profile. You can set the `HF_TOKEN` environment variable on the workspace instead, but anyone using that workspace can then read it.

The web interface only listens inside the session, and usage reporting is turned off.

## Tags
- `latest`, `1.19.0-rolling` - Kasm Workspaces 1.19 and older
- `1.20.0-rolling` - Kasm Workspaces 1.20 and newer

## Manual Run

```bash
sudo docker run --rm -it --shm-size=2g -p 6901:6901 -e VNC_PW=password --gpus all sccr.sullyschoice.net/sullyschoice/kasm-trellis:latest
```

Access via your browser: `https://<your ip>:6901` username: `kasm` , password: `password`

## Build
```bash
sudo docker build -t trellis:latest -f Dockerfile .
# Kasm 1.20 variant
sudo docker build --build-arg BASE_TAG=develop -t trellis:1.20.0-rolling -f Dockerfile .
```

## Licenses
TRELLIS.2 is MIT licensed. The image also contains nvdiffrast and nvdiffrec, whose NVIDIA licenses only allow non-commercial use. The license texts are in `/opt/trellis/licenses`.
