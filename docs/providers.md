# Add a provider

A provider is a JSON file in `~\.myjavamanager\providers` (create the folder). Its file name is the provider name: `Microsoft.json` is used with `-Provider Microsoft`.
A file named after a built-in provider (e.g. `Zulu.json`) replaces it.

> [!WARNING]
> Only add provider files you trust as much as a script: a provider chooses the Java that ends up on your Path.
> The checksum detects a corrupted download, not a malicious provider. Only HTTPS and local file URIs are allowed, and redirects must stay on HTTPS.

The file tells which versions exist and where to find a package of a version. There are two ways to find a package:

- **From an API** (`package.uri` is set): the module calls `package.uri`, which must return a JSON list of packages, and uses the first one matching `package.filter`.
  `package.name`, `package.link` and `package.checksum` are then fields of that package.
- **At a known address** (no `package.uri`): `package.name` and `package.link` are templates, and the checksum is read from the file at `package.checksumUri`.

In every URI, name and filter value, `{version}` is replaced by the Java feature version (e.g. `21`) and `{arch}` by the provider's name of the system architecture (see `architectures`).

| Field | Required | Description |
| --- | --- | --- |
| `architectures` | Yes | Maps the system architecture (`x64`, `ARM64`) to the provider's name for it, e.g. `{ "x64": "x64", "ARM64": "aarch64" }`. On a system whose architecture is not listed, the download fails. |
| `versions.available` | Yes | Versions you can download: a list (`[17, 21, 25]`), or the field holding the list in the response of `versions.uri`. When the response is a list of packages, the field is read from each package. |
| `versions.lts` | Yes | LTS versions, in the same form (`[]` if none: the latest version is then the non-interactive default). |
| `versions.uri` | When versions are fields | URI of the API returning the versions. `{version}` is not replaced in it. The next pages are read too when the response has a `Link` header. |
| `versions.ltsUri` | No | URI of the API returning the LTS versions, when it is not `versions.uri`. `{version}` is not replaced in it. |
| `package.uri` | No | URI of the API returning the list of packages of a version. |
| `package.filter` | No | With `package.uri`: fields a package must have, with their values. All must match (text comparison, case-insensitive). |
| `package.name` | Yes | Name of the package, shown in messages. With `package.uri`, it must be the name of the top-level directory of the archive (with or without `.zip`): `Update-Java` uses it to tell whether the latest update is installed. |
| `package.link` | Yes | Download link of the package, a ZIP archive. |
| `package.checksum` | With `package.uri` | Field holding the SHA256 checksum of the archive (64 hexadecimal characters). |
| `package.checksumUri` | Without `package.checksum` | URI of a text file starting with the SHA256 checksum (e.g. `<checksum>  <file name>`). |
| `allPackages` | No | Where to find all the updates of a version, to install an exact one, e.g. `Install-Java 21.0.2`. Without it, only the latest update can be installed. |
| `allPackages.uri` | With `allPackages` | URI of the API returning the list of packages of all the updates of `{version}`. The next pages are read too when the response has a `Link` header. |
| `allPackages.version` | With `allPackages` | List of the fields holding each number of the version, e.g. `["java_version.0", "java_version.1", "java_version.2"]`. A missing number is 0. |
| `allPackages.name`, `allPackages.link`, `allPackages.checksum` | With `allPackages` | Same as the fields of `package`, in the response of `allPackages.uri`. A package without one of them is ignored. There is no filter: select the Windows JDK packages in the URI. |

Fields are written with dots from the response, or from the package for `package.*` and `allPackages.*` fields: `binary.package.link`. A number is a position in a list: `java_version.0` is its first item. Except in `allPackages`, a missing field is empty, and the download fails with a message naming the problem.

Limits: the archive must be a ZIP file with a single top-level directory (the Java home), the checksum must be SHA256, and the API must return its list of packages at the top level of the response (filter in the query string of `package.uri` when the API allows it, as in the built-in Zulu provider).

The [built-in providers](../Source/Data/Providers) use the same format. Examples of other providers, at a known address and with a fixed list of versions:

<details>
<summary>Microsoft Build of OpenJDK (<code>Microsoft.json</code>)</summary>

```json
{
  "architectures": { "x64": "x64", "ARM64": "aarch64" },
  "versions": { "available": [11, 17, 21, 25], "lts": [11, 17, 21, 25] },
  "package": {
    "name": "microsoft-jdk-{version}",
    "link": "https://aka.ms/download-jdk/microsoft-jdk-{version}-windows-{arch}.zip",
    "checksumUri": "https://aka.ms/download-jdk/microsoft-jdk-{version}-windows-{arch}.zip.sha256sum.txt"
  }
}
```

</details>

<details>
<summary>Amazon Corretto (<code>Corretto.json</code>, x64 only)</summary>

```json
{
  "architectures": { "x64": "x64" },
  "versions": { "available": [8, 11, 17, 21, 25], "lts": [8, 11, 17, 21, 25] },
  "package": {
    "name": "amazon-corretto-{version}",
    "link": "https://corretto.aws/downloads/latest/amazon-corretto-{version}-{arch}-windows-jdk.zip",
    "checksumUri": "https://corretto.aws/downloads/latest_sha256/amazon-corretto-{version}-{arch}-windows-jdk.zip"
  }
}
```

</details>

With a fixed list of versions, update the file when the vendor releases a new feature version.
