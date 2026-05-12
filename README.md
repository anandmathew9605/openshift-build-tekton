# openshift-build-tekton

A minimal Python Flask app to learn OpenShift build strategies hands-on.

## Repo layout

```
.
├── app.py                          # Flask hello world
├── requirements.txt                # flask + gunicorn
├── Dockerfile                      # used by Docker build strategy
└── openshift/
    ├── imagestream.yaml            # create this first
    ├── buildconfig-s2i.yaml        # S2I strategy
    ├── buildconfig-docker.yaml     # Docker strategy
    └── deployment.yaml             # Deployment + Service + Route
```

---

## Part 1 — S2I build strategy

### Step 1: Apply the ImageStream (do this once)

```bash
oc apply -f openshift/imagestream.yaml
oc get is hello-openshift            # should show "hello-openshift" with no tags yet
```

### Step 2: Apply the S2I BuildConfig

```bash
oc apply -f openshift/buildconfig-s2i.yaml
oc get bc                             # hello-openshift-s2i
```

### Step 3: Watch the build

The ConfigChange trigger fires immediately on apply. Watch it:

```bash
oc logs -f bc/hello-openshift-s2i
```

Or in a second terminal:

```bash
watch oc get builds
# NAME                    TYPE      STATUS     STARTED
# hello-openshift-s2i-1   Source    Running    5s ago
```

### Step 4: Confirm the image landed in the ImageStream

```bash
oc describe is hello-openshift
# Should show tag :s2i with a SHA digest
```

### Step 5: Deploy and expose

```bash
oc apply -f openshift/deployment.yaml

# Get the public URL
oc get route hello-openshift
curl https://<route-host>/
curl https://<route-host>/health
```

Response will show `"build_strategy": "s2i"`.

---

## Part 2 — Docker build strategy (same app, different strategy)

### Step 1: Apply the Docker BuildConfig

```bash
oc apply -f openshift/buildconfig-docker.yaml
oc logs -f bc/hello-openshift-docker
```

### Step 2: Confirm :docker tag in ImageStream

```bash
oc describe is hello-openshift
# Now you should see both :s2i and :docker tags
```

### Step 3: Switch the Deployment to the Docker image

Edit `openshift/deployment.yaml` — change:
```yaml
image: hello-openshift:s2i
```
to:
```yaml
image: hello-openshift:docker
```

Then apply:
```bash
oc apply -f openshift/deployment.yaml
oc rollout status deployment/hello-openshift
curl https://<route-host>/
# Response shows "build_strategy": "docker"
```

---

## Useful commands

```bash
# List all builds with status
oc get builds

# Stream logs of latest build
oc logs -f bc/hello-openshift-s2i

# Manually re-trigger a build
oc start-build hello-openshift-s2i --follow
oc start-build hello-openshift-docker --follow

# Build from local source (skips Git clone)
oc start-build hello-openshift-s2i --from-dir=. --follow

# See what image a tag resolves to
oc get istag hello-openshift:s2i -o jsonpath='{.image.dockerImageReference}'

# Roll back to previous deployment
oc rollout undo deployment/hello-openshift

# Delete everything and start over
oc delete bc hello-openshift-s2i hello-openshift-docker
oc delete is hello-openshift
oc delete deployment,svc,route hello-openshift
```

---

## What to notice

| | S2I | Docker |
|---|---|---|
| Needs Dockerfile? | No | Yes |
| Build logs show | `assemble` script running | `RUN`, `COPY` layers |
| Base image updates | Automatic (ImageChange trigger) | Manual (update Dockerfile FROM) |
| Customisation | Limited to env vars + `.s2i/` hooks | Full Dockerfile control |
| Good for | Standard language stacks | Custom runtimes, multi-stage builds |