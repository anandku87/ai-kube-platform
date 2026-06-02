import { useState } from "react";
import axios from "axios";
import "./App.css";

function App() {

  const [repoUrl, setRepoUrl] = useState("");
  const [appName, setAppName] = useState("");

  const [loading, setLoading] = useState(false);

  const [result, setResult] = useState(null);

  const [error, setError] = useState("");

  const API = import.meta.env.VITE_API_BASE_URL;

  const deployApp = async () => {

    setLoading(true);

    setError("");

    setResult(null);

    try {

      const response = await axios.post(
        `${API}/full-pipeline`,
        {
          repo_url: repoUrl,
          app_name: appName
        }
      );

      setResult(response.data);

    } catch (err) {

      console.error("Deployment error:", err);

      setError(
        err.response?.data?.detail ||
        err.message ||
        "Deployment failed"
      );
    }

    setLoading(false);
  };

  return (
    <div className="page">

      <div className="hero">

        <h1>🚀 AI Kubernetes Platform</h1>

        <p>
          Deploy applications to Kubernetes without DevOps expertise
        </p>

      </div>

      <div className="card">

        <div className="input-group">

          <label>GitHub Repository URL</label>

          <input
            type="text"
            placeholder="https://github.com/example/repo.git"
            value={repoUrl}
            onChange={(e) => setRepoUrl(e.target.value)}
          />

        </div>

        <div className="input-group">

          <label>Application Name</label>

          <input
            type="text"
            placeholder="petclinic"
            value={appName}
            onChange={(e) => setAppName(e.target.value)}
          />

        </div>

        <button
          onClick={deployApp}
          disabled={loading}
        >
          {
            loading
            ? "⚙️ Deploying..."
            : "🚀 Deploy Application"
          }
        </button>

      </div>

      {
        loading && (
          <div className="status-card">

            <h3>Deployment Pipeline Running</h3>

            <div className="steps">

              <p>🔍 Analyzing Repository...</p>

              <p>🐳 Generating Dockerfile...</p>

              <p>📦 Generating Helm Chart...</p>

              <p>☸️ Deploying to Kubernetes...</p>

            </div>

          </div>
        )
      }

      {
        error && (
          <div className="error-card">

            <h3>❌ Deployment Failed</h3>

            <p>{error}</p>

          </div>
        )
      }

      {
        result && (
          <div className="result-card">

            <h2>✅ Deployment Successful</h2>

            <div className="result-section">

              <h3>Repository Analysis</h3>

              <pre>
                {JSON.stringify(result.analysis, null, 2)}
              </pre>

            </div>

            <div className="result-section">

              <h3>Deployment Result</h3>

              <pre>
                {JSON.stringify(result.deployment, null, 2)}
              </pre>

            </div>

          </div>
        )
      }

    </div>
  );
}

export default App;