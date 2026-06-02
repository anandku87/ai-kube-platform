import yaml
import os


def generate_helm_chart(app_name, image, port):

    values = {
        "appName": app_name,

        "image": {
            "repository": image,
            "tag": "latest"
        },

        "service": {
            "port": port
        },

        "containerPort": port
    }

    output_dir = "../helm-templates/generic"

    os.makedirs(output_dir, exist_ok=True)

    values_file = f"{output_dir}/values.yaml"

    with open(values_file, "w") as file:
        yaml.dump(values, file)

    return {
        "message": "Helm values generated successfully",
        "values_file": values_file,
        "values": values
    }
