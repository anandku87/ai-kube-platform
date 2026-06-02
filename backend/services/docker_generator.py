from openai import OpenAI
from dotenv import load_dotenv
import os

load_dotenv()

client = OpenAI(
    api_key=os.getenv("GROQ_API_KEY"),
    base_url="https://api.groq.com/openai/v1"
)

def generate_dockerfile(app_type: str):

    prompt = f"""
    Generate a production-ready Dockerfile
    for a {app_type} application.

    Use best practices.
    """

    response = client.chat.completions.create(
    model="llama-3.3-70b-versatile",
    messages=[
        {
            "role": "system",
            "content": """
            You are a DevOps automation engine.

            Return ONLY raw Dockerfile content.

            Never explain anything.
            Never use markdown.
            Never use code blocks.
            """
        },
        {
            "role": "user",
            "content": prompt
        }
    ]
)
    

    return response.choices[0].message.content

    dockerfile_path = os.path.join(GENERATED_DIR, "Dockerfile")

    print(f"Saving Dockerfile to: {dockerfile_path}")

    with open(dockerfile_path, "w") as f:
        f.write(result)

    print("Dockerfile saved successfully")

    return result