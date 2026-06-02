import subprocess


def deploy_application(app_name):

    command = [
        "helm",
        "upgrade",
        "--install",
        app_name,
        "../helm-templates/generic"
    ]

    result = subprocess.run(
        command,
        capture_output=True,
        text=True
    )

    return {
        "stdout": result.stdout,
        "stderr": result.stderr,
        "returncode": result.returncode
    }