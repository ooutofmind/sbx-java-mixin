# Codex with Java

This POC uses Docker's official Codex workload and a Java mixin built from Eclipse Temurin. The mixin supports Java 25 and 27 and defaults to 25. It adds the JDK's `bin` directory to the sandbox path, and the environment file sets `JAVA_HOME` so project wrappers can locate the JDK.

## Set up the Buildx builder

Create the named builder once. If it already exists, reuse it.

```sh
docker buildx create --name sbx-kit-builder --driver docker-container --bootstrap
```

The `docker-container` driver runs a dedicated BuildKit container. We select it with `--builder sbx-kit-builder` for kit builds. The explicit registry exporter pushes the OCI manifest straight to the registry and preserves the Sandbox Kit descriptor annotation. Our earlier Docker Schema 2 export omitted that annotation, and `sbx` failed to load the published mixin. [Docker Container build driver](https://docs.docker.com/build/builders/drivers/docker-container/) · [Registry exporter](https://docs.docker.com/build/exporters/image-registry/)

## Publish the mixin

Build from `java.yaml` so Buildx invokes the Sandbox Kit frontend. The `javaVersion` argument selects the Temurin image and sets the Java version advertised by the mixin. This example publishes an Arm64 build for Java 27. Set `java_version=25` to publish the Java 25 variant.

```sh
java_version=27
image="docker.io/outofmind/sbx-mixin-java:${java_version}-jdk"

docker buildx build --builder sbx-kit-builder \
  -f kits/java/java.yaml \
  --build-arg "javaVersion=$java_version" \
  --platform linux/arm64 --provenance=false \
  --output type=registry,oci-mediatypes=true \
  -t "$image" kits/java

docker buildx imagetools inspect --raw "$image" |
  jq -e '.mediaType == "application/vnd.oci.image.manifest.v1+json" and
    (.annotations["vnd.docker.sandbox.kit.descriptor"] | type == "string" and length > 0)'
```

After the manifest check passes, select the published tag in `sbxenv.yaml`. For Java 27, replace the Java mixin reference with `docker.io/outofmind/sbx-mixin-java:27-jdk`.

## Run and verify

From this directory, review the environment plan and launch Codex.

```sh
sbx env plan .
sbx env run .
```

In a second terminal, run these checks from the same directory.

```sh
sbx env exec . -- sh -ec '
  java --version
  javac --version
  jar --version
  test -x "$JAVA_HOME/bin/javac"
  work=$(mktemp -d)
  trap "rm -rf -- \"$work\"" EXIT
  printf "%s\n" "class Hello { public static void main(String[] args) { System.out.println(Runtime.version()); } }" > "$work/Hello.java"
  javac "$work/Hello.java"
  java -cp "$work" Hello
'
```

To use the mixin from another project's environment file, point its `kits` entry at the local mixin directory and set `JAVA_HOME` to `/opt/java/openjdk`. Relative kit paths are resolved from the directory containing the environment file.

To add another Java major, verify its Temurin image tag and update the allowed values in `java.yaml`.
