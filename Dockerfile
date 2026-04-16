FROM docker:27-cli

ARG TARGETARCH

RUN apk add --no-cache curl bash jq sed openssl

# Install kubectl (arch-aware)
RUN curl -LO "https://dl.k8s.io/release/$(curl -Ls https://dl.k8s.io/release/stable.txt)/bin/linux/${TARGETARCH}/kubectl" \
    && chmod +x kubectl && mv kubectl /usr/local/bin/

# Install kind (arch-aware)
RUN curl -Lo ./kind "https://kind.sigs.k8s.io/dl/latest/kind-linux-${TARGETARCH}" \
    && chmod +x kind && mv kind /usr/local/bin/

# Install helm (auto-detects arch)
RUN curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install argocd CLI (arch-aware)
RUN curl -sSL -o argocd "https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-${TARGETARCH}" \
    && chmod +x argocd && mv argocd /usr/local/bin/

# Bake in scripts
COPY entrypoint.sh  /usr/local/bin/entrypoint.sh
COPY setup-demo.sh  /usr/local/bin/setup-demo.sh
COPY teardown.sh    /usr/local/bin/teardown.sh
RUN chmod +x /usr/local/bin/entrypoint.sh \
             /usr/local/bin/setup-demo.sh \
             /usr/local/bin/teardown.sh

WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
