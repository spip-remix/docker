# spip/docs

Documentation container for SPIP projects: [Zensical](https://zensical.org/) and the scripts of the
`spip-docs` GitLab CI component, which builds documentation sites and publishes them on GitLab Pages
(`pages.spip.net`).

Source, issues and build script: [github.com/spip-remix/docker](https://github.com/spip-remix/docker)

## Supported tags

<!-- tags:start -->
| Tags | Zensical | Python |
|---|---|---|
| `1`, `1.0`, `1.0.0` | 0.1.4 | 3.15 |
<!-- tags:end -->

The tag is the version of the image: a new Zensical version or a change in the scripts makes a new
image version. The versions of Zensical and Python are also in the image labels
(`net.spip.docs.zensical`, `net.spip.docs.python`).

## What's inside

- Python (Debian slim image) and Zensical,
- `spip-docs-check-head`: exits with code 75 when the commit of the pipeline is no longer the head of
  the default branch, so that an older pipeline does not overwrite the site of a newer one,
- `spip-docs-assemble`: assembles the documentation of several branches into one site, with
  `versions.json` for the version selector of the theme, a redirection and a 404 page at the root,
- `spip-docs-publish`: triggers a pipeline on the default branch, to republish the site after a change
  in the documentation of another branch.

The scripts read the GitLab CI predefined variables (`CI_*`) and the `SPIP_DOCS_*` variables set by
the component. The container runs as root in `/build/app`, like the Python image.

## In GitLab CI

Through the `spip-docs` component of [spip-league/gitlab-ci](https://git.spip.net/spip-league/gitlab-ci):

```yaml
include:
  - component: $CI_SERVER_FQDN/spip-league/gitlab-ci/spip-docs@2
```

## Locally

Mount your project in `/build/app`:

```bash
docker run --rm -v "$(pwd)":/build/app spip/docs:1 zensical build --strict
docker run --rm -it -p 8000:8000 -v "$(pwd)":/build/app spip/docs:1 zensical serve -a 0.0.0.0:8000
```

Local shortcuts:

```bash
alias spip-docs='docker run --rm -v "$(pwd)":/build/app spip/docs:1'
alias spip-docs-serve='docker run --rm -it -p 8000:8000 -v "$(pwd)":/build/app spip/docs:1 zensical serve -a 0.0.0.0:8000'

spip-docs zensical build --strict   # same check as the CI
spip-docs-serve                     # preview on http://localhost:8000/
```

Add them to your `~/.zshrc` or `~/.bashrc` to keep them.
