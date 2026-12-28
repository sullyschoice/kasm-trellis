"""Checks or saves the Hugging Face access that TRELLIS.2 needs.

hf_access.py check   exit 0 if every gated model can be downloaded
hf_access.py login   read a token from stdin and save it in the user's profile
"""
import sys

from huggingface_hub import auth_check, login

GATED = ["facebook/dinov3-vitl16-pretrain-lvd1689m", "briaai/RMBG-2.0"]


def check():
    for repo in GATED:
        try:
            auth_check(repo)
        except Exception as error:
            print(f"No access to {repo}: {type(error).__name__}")
            return 1
    return 0


def save():
    token = sys.stdin.read().strip()
    if not token:
        return 1
    try:
        login(token=token, add_to_git_credential=False)
    except Exception as error:
        print(f"Token not accepted: {type(error).__name__}")
        return 1
    return 0


sys.exit({"check": check, "login": save}[sys.argv[1]]())
