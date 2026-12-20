set -e

NAME="core/coraine"
SOURCE="quay.io/seamware/coraine"
DOCKER_TARGET="fiware/coraine"
QUAY_TARGET="quay.io/fiware/coraine"

REPOSITORY="$(git rev-parse --show-toplevel)/$NAME"

# Release tags are vX.Y.Z; the repo also carries non-release tags (e.g. etsi-cov-base-20261119),
# so take the highest vX.Y.Z by version order, skipping pre-releases (vX.Y.Z-rc1).
VERSIONv=""
for t in $(git -C $REPOSITORY tag --list 'v[0-9]*.[0-9]*.[0-9]*' --sort=-v:refname); do
    if [[ $t != *-* ]]; then
        VERSIONv=$t
        break
    fi
done
if [ -z "$VERSIONv" ]; then
    echo "$SOURCE - no vX.Y.Z release tag found in $REPOSITORY"
    exit 1
fi
VERSION=${VERSIONv#"v"}
DATE=`git -C $REPOSITORY log -1 --format=%ai $VERSIONv | awk '{print $1}'`

function toEpoch {
    date -d "$1" +%s 2>/dev/null || date -jf %Y-%m-%d "$1" +%s
}

function dateDiff {
    CURRENTDATE=`date +"%Y-%m-%d"`
    echo $(( ($(toEpoch "$CURRENTDATE") - $(toEpoch "$1")) / 86400 ))
}
echo "$SOURCE - $VERSION - $(dateDiff $DATE) days old."

function clone {
   echo 'cloning from '"$1 $2"' to '"$3"
   skopeo copy --multi-arch all docker://"$1":"$2"  docker://"$3":"$2"

   if ! [ -z "$4" ]; then
        echo 'pushing '"$1 $2"' to latest'
        skopeo copy --multi-arch all docker://"$1":"$2"  docker://"$3":latest
   fi
}

for i in "$@" ; do
    if [[ $i == "docker" ]]; then
        clone "$SOURCE" "$VERSION" "$DOCKER_TARGET" true
    fi
    if [[ $i == "quay" ]]; then
        clone "$SOURCE" "$VERSION" "$QUAY_TARGET" true
    fi
    echo ""
done
