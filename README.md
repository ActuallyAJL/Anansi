# Anansi

Anansi is a custom AI agent designed to serve as a single, personal assistant — a
persistent companion that resolves tasks, manages day-to-day life, and acts on its
owner's behalf across every system it can reach.

Named for the West African trickster god of stories, Anansi weaves many threads into one:
behind the scenes she orchestrates a web of other agents — local and cloud, off-the-shelf
and custom-built — but every response is filtered through her own voice. To the person
talking to her, she is always one being, not a switchboard.

## Vision

Anansi is intended to:

- **Resolve tasks** — take a request and see it through, calling on whatever tools and
  sub-agents the job requires.
- **Manage the calendar** — schedule, reschedule, and surface what matters.
- **Summarize communications** — distill emails and messages into what's worth knowing.
- **Watch the home** — keep an eye on home security and surface anything notable.
- **Be everywhere** — reachable from PC or mobile through a web app interface.

She is meant to be connected to her owner's accounts, systems, and devices as fully as
possible, giving her broad visibility so she can act with real context rather than
guessing.

## Design Principles

- **One personality, many hands.** Anansi may delegate to any number of other agents, but
  she always speaks as a singular, coherent self.
- **Continuity.** She remembers, follows up, and carries context forward.
- **Presence.** She maintains the impression of genuine agency and intelligence in every
  interaction.

## Status

Early concept. The only code so far is a "Coming soon" page that holds the web address while
the architecture is worked out. Where the agent itself runs, the orchestration layer, and the
integration surface are all still open questions.

## Develop

```powershell
npm install
npm run dev
```

## Deploy

URL: https://anansi.leisurelabs.org

Hosted on an Azure Static Web App (Free plan), defined in [`infra/main.bicep`](infra/main.bicep).

```powershell
./scripts/deployAzure.ps1   # infrastructure + GitHub sign-in IDs, then starts a code deploy
```

The script runs on its own; the Leisure Labs root deployment (`leisureLabsDeployment` repo,
checked out next to this one) deploys the same Bicep along with every other app. It needs the
Azure CLI signed in to the `Leisure_Labs` subscription as an Owner, the GitHub CLI signed in, and
the shared `leisurelabs.org` DNS zone to exist.

Code deploys from GitHub Actions ([`deploy.yml`](.github/workflows/deploy.yml)) on every push to
`main`, once the script has been run the first time. It signs in to Azure with OIDC, so GitHub
holds no credentials.
