#!/bin/bash

VI="godot/Resources/version_info.txt"

commit=$(git rev-parse --short HEAD)
version=$("$(dirname "$0")/get_version_tag.sh")
suffix="local"
build_type=${1:-unknown}
if [ ${version:+1} ]
then
	version=$(echo ${version}|cut -d'-' -f1)
	suffix=""
	# suffix=$(echo ${version}|cut -d'-' -f2)
else
	version=v0.0.0
	suffix="unknown"
	echo "Contains HEAD"
	git tag -l --contains HEAD
	echo "Points At HEAD"
	git tag --points-at HEAD
fi
echo version ${version}
echo build_type ${build_type}
echo suffix ${suffix}

cat <<EOF >${VI}
commit=${commit}
build_type=${build_type}
version=${version}
suffix=${suffix}
EOF

echo ${PWD}
echo ${VI}
cat ${VI}
