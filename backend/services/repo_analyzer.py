import os
import shutil
from git import Repo

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TEMP_DIR = os.path.join(BASE_DIR, "temp-repos")

os.makedirs(TEMP_DIR, exist_ok=True)


def analyze_repository(repo_url):

    repo_name = repo_url.split("/")[-1].replace(".git", "")

    repo_path = os.path.join(TEMP_DIR, repo_name)

    if os.path.exists(repo_path):
        shutil.rmtree(repo_path)

    Repo.clone_from(repo_url, repo_path)

    detected = {
        "framework": "unknown",
        "build_tool": "unknown",
        "port": 8080
    }

    files = os.listdir(repo_path)

    if "package.json" in files:
        detected["framework"] = "nodejs"
        detected["build_tool"] = "npm"
        detected["port"] = 3000

    elif "pom.xml" in files:
        detected["framework"] = "springboot"
        detected["build_tool"] = "maven"
        detected["port"] = 8080

    elif "build.gradle" in files:
        detected["framework"] = "springboot"
        detected["build_tool"] = "gradle"
        detected["port"] = 8080

    elif "requirements.txt" in files:
        detected["framework"] = "python"
        detected["build_tool"] = "pip"
        detected["port"] = 5000

    return detected
