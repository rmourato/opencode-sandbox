FROM python:3.13-slim

# System dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    ca-certificates \
    wget \
    zip \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Install uv (Python package manager)
RUN curl -LsSf https://astral.sh/uv/install.sh | sh
ENV PATH="/root/.local/bin:$PATH"

# Configure uv to use .venv-opencode instead of .venv
ENV UV_PROJECT_ENVIRONMENT=.venv-opencode

# Install Node.js 22 LTS
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install Prettier globally
RUN npm install -g prettier

# Install powershell and dotnet 11
RUN wget https://packages.microsoft.com/config/debian/13/packages-microsoft-prod.deb -O packages-microsoft-prod.deb \
    && dpkg -i packages-microsoft-prod.deb \
    && rm packages-microsoft-prod.deb \
    && apt-get update \
    && apt-get install -y powershell \
    && apt-get install -y dotnet-sdk-11.0 \
    && rm -rf /var/lib/apt/lists/*

# Install dotnet-ef tooling
ENV PATH="${PATH}:/root/.dotnet/tools"
RUN dotnet tool install --global dotnet-ef

# Install OpenCode
RUN curl -fsSL https://opencode.ai/v2/install | bash
ENV PATH="/root/.opencode/bin:$PATH"

# Pre-pull Serena via uvx to reduce container start-up time
RUN uvx --from git+https://github.com/oraios/serena serena start-mcp-server --help > /dev/null 2>&1 && echo "✓ serena pre-pulled with uvx" || echo "✗ pre-pulling serena with uvx failed"

# Create Serena configuration
ENV SERENA_HOME=/serena
RUN mkdir -p $SERENA_HOME && \
    cat > $SERENA_HOME/serena_config.yml << 'EOF'
gui_log_window: False
web_dashboard: True
web_dashboard_listen_address: 0.0.0.0
web_dashboard_open_on_launch: False
projects: []
EOF

# Configure git with safe directory for mounted workspace and set working directory
RUN git config --global --add safe.directory '/workspace'
WORKDIR /workspace

# Verify installations
RUN echo "Checking installations..." \
    && (node --version > /dev/null 2>&1 && echo "✓ node installed" || echo "✗ node not installed") \
    && (npm --version > /dev/null 2>&1 && echo "✓ npm installed" || echo "✗ npm not installed") \
    && (python --version > /dev/null 2>&1 && echo "✓ python installed" || echo "✗ python not installed") \
    && (uv --version > /dev/null 2>&1 && echo "✓ uv installed" || echo "✗ uv not installed") \
    && (prettier --version > /dev/null 2>&1 && echo "✓ prettier installed" || echo "✗ prettier not installed") \
    && (pwsh -v > /dev/null 2>&1 && echo "✓ powershell installed" || echo "✗ powershell not installed") \
    && (dotnet --list-sdks > /dev/null 2>&1 && echo "✓ dotnet installed" || echo "✗ dotnet not installed") \
    && (dotnet ef --version > /dev/null 2>&1 && echo "✓ dotnet ef installed" || echo "✗ dotnet ef not installed") \
    && (opencode --version > /dev/null 2>&1 && echo "✓ opencode installed" || echo "✗ opencode not installed")

# Keep container running
CMD ["tail", "-f", "/dev/null"]
