from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from services.docker_generator import generate_dockerfile
from services.helm_generator import generate_helm_chart
from services.deployer import deploy_application
from services.repo_analyzer import analyze_repository
from services.pipeline import run_pipeline

app = FastAPI()

# CORS FIX
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# HEALTH CHECK
@app.get("/")
def root():
    return {"message": "AI Kubernetes Platform Running"}

# ANALYZE REPOSITORY
@app.post("/analyze-repo")
def analyze_repo(payload: dict):

    repo_url = payload["repo_url"]

    result = analyze_repository(repo_url)

    return result

# GENERATE DOCKERFILE
@app.post("/generate-dockerfile")
def dockerfile(payload: dict):

    app_type = payload["app_type"]

    result = generate_dockerfile(app_type)

    return {
        "dockerfile": result
    }

# GENERATE HELM VALUES
@app.post("/generate-helm")
def helm(payload: dict):

    result = generate_helm_chart(
        app_name=payload["app_name"],
        image=payload["image"],
        port=payload["port"]
    )

    return result

# DEPLOY APPLICATION
@app.post("/deploy")
def deploy(payload: dict):

    result = deploy_application(
        app_name=payload["app_name"]
    )

    return result

# FULL PIPELINE
@app.post("/full-pipeline")
def pipeline(payload: dict):

    result = run_pipeline(payload)

    return result