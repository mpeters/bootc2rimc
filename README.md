# bootc2rimc.sh

A utility script to create a Reference Integrity Measurment image from a bootc container image

## Installation

This is a simple bash script that should just be copiable. It does require that the following are installed:

    * wget
    * podman

## Usage

```
    Usage: ./bootc2rimc.sh -i/--image BOOTC_IMAGE [-h/--help]

    optional arguments:
        -o/--output_image IMAGE_NAME (optional name of resulting rimc image. Defaults to altering BOOTC_IMAGE, replacing "bootc" with "rimc")
        -h/--help                    (show this message and exit)
```

```bash
./bootc2rimc.sh --image quay.io/fedora/fedora-bootc:43

./bootc2rimc.sh --image quay.io/fedora/fedora-bootc:43 --output example.com/private/fedora-43-rimc
```

## Contributing

Pull requests are welcome. For major changes, please open an issue first
to discuss what you would like to change.

Please make sure to update tests as appropriate.

## License

[Apache 2](https://choosealicense.com/licenses/apache-2.0/)
