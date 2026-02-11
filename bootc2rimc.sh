#!/usr/bin/bash
set -e

USAGE=$(cat <<-END
    Usage: $0 -i/--image BOOTC_IMAGE [-h/--help]

    optional arguments:
        -o/--output_image IMAGE_NAME (optional name of resulting rimc image. Defaults to altering BOOTC_IMAGE, replacing "bootc" with "rimc")
        -h/--help                    (show this message and exit)
END
)

while [[ $# -gt 0 ]]
do
    key="$1"

    case $key in
        -i=*|--image=*)
        IMAGE=$(echo $key | cut -d '=' -f 2)
        ;;
        -i|--image)
        IMAGE=$2
        shift
        ;;
        -o=*|--output_image=*)
        OUTPUT=$(echo $key | cut -d '=' -f 2)
        ;;
        -o|--output_file)
        OUTPUT=$2
        shift
        ;;
        -h|--help)
        printf "%s\n" "$USAGE"
        exit 0
        shift
        ;;
        *)
                # unknown option
        ;;
        esac
        shift
done

if [[ -z $IMAGE ]]
then
    printf "%s\n" "$USAGE"
    exit 1
fi

if [[ -z $OUTPUT ]]
then
    OUTPUT=$(echo "${IMAGE/bootc/rimc}")
fi
echo "Creating RIMC image: ${OUTPUT} from ${IMAGE}"

# do all our scratch work in a temporary directory
TEMP_DIR=$(mktemp -d -t 'bootc2rimc-XXXXXX')
pushd $TEMP_DIR > /dev/null

# Get the file-integrity measureents
echo "Collecting file-integrity measurements (this might take a while)"
touch file-integrity.txt

# download the create_runtime_policy.sh from Keylime
wget -q https://raw.githubusercontent.com/keylime/keylime/refs/heads/master/scripts/create_runtime_policy.sh
chmod +x create_runtime_policy.sh

# create an entrypoint script to run in the bootccontainer
cat > measure_bootc_files.sh <<END
#!/usr/bin/bash
set -e
pushd /var/run/ > /dev/null
#TODO - remove convert_runtime_policy.py error from upstream create_runtime_policy.sh
bash create_runtime_policy.sh -o file-integrity.txt -a sha256sum -s '/etc' -y none > /dev/null 2>&1
TMP_MEASUREMENTS=\$(ls -t /tmp/*/allowlist/file-integrity.txt | head -n 1)
cp \$TMP_MEASUREMENTS file-integrity.txt
popd > /dev/null
END
chmod +x measure_bootc_files.sh

# run the script to collect the file-integrity measurements inside of a container using the given bootc image
podman run --rm -v $TEMP_DIR/create_runtime_policy.sh:/var/run/create_runtime_policy.sh -v $TEMP_DIR/file-integrity.txt:/var/run/file-integrity.txt -v $TEMP_DIR/measure_bootc_files.sh:/var/run/measure_bootc_files.sh --security-opt label=disable -it $IMAGE /var/run/measure_bootc_files.sh

# cleanup unwanted files in the final image
rm create_runtime_policy.sh measure_bootc_files.sh

# create the new container image
echo "Creating new image"
tar -czf ${TEMP_DIR}.tar.gz -C ${TEMP_DIR} .
podman image import -m "Reference Integrity Measurements for ${IMAGE}" -q ${TEMP_DIR}.tar.gz ${OUTPUT} --change LABEL=source-image=${IMAGE} > /dev/null
echo "New image created at ${OUTPUT}"


popd > /dev/null
rm -rf ${TEMP_DIR} ${TEMP_DIR}.tar.gz
