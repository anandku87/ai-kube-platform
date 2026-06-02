from services.repo_analyzer import analyze_repository
from services.docker_generator import generate_dockerfile
from services.helm_generator import generate_helm_chart
from services.deployer import deploy_application


def run_pipeline(repo_url, app_name):

    analysis = analyze_repository(repo_url)

    framework = analysis["framework"]

    dockerfile = generate_dockerfile(framework)

    helm = generate_helm_chart(
        app_name=app_name,
        image="nginx",
        port=analysis["port"]
    )

    deployment = deploy_application(app_name)

    return {
        "analysis": analysis,
        "dockerfile_generated": True,
        "helm_generated": helm,
        "deployment": deployment
    }
