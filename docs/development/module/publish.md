# Module - Publish

## Publish a release

The [release workflow](../../../.github/workflows/release.yml) publishes the module to PowerShell Gallery and creates the GitHub release when a version tag is pushed.

1. [Bump the version](versioning.md) and rename the "Unreleased" section of `CHANGELOG.md` to `[M.m.p] - <date>`, in a pull request.
2. Once it is merged, tag `main`:

    ```powershell
    git switch main
    git pull
    git tag -a vM.m.p -m "vM.m.p"
    git push origin vM.m.p
    ```

The workflow needs a PowerShell Gallery API key, allowed to push new versions of `MyJavaManager`, in the `PSGALLERY_API_KEY` secret of the repository.
Keys expire: to set a new one, run `gh secret set PSGALLERY_API_KEY`.

## Publish manually

Create an environment variable on your system as `MyJavaManager_API_KEY` and set its value with the key.

Then, test and publish the module:

```powershell
.\build.ps1 Publish -Bootstrap
```
