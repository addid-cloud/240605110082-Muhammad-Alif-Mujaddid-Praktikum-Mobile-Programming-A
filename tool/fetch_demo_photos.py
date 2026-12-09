"""Download the three attributed demo photos; see assets/images/CREDITS.md."""
from pathlib import Path
from urllib.request import Request, urlopen

IMAGES = {
    "raja-ampat": "5/57/Piaynemo_Raja_Ampat.jpg",
    "bromo": "8/8b/Mount_Bromo_wide_panorama.jpg",
    "ubud": "a/ac/Rice_Terrace_in_Ubud.jpg",
}


def main():
    target = Path(__file__).resolve().parent.parent / "assets" / "images"
    target.mkdir(parents=True, exist_ok=True)
    for name, source in IMAGES.items():
        url = ("https://thumb.wikimedia.org/wikipedia/commons/thumb/"
               f"{source}/960px-{source.split('/')[-1]}")
        request = Request(url, headers={"User-Agent": "JelajahIndonesiaDemo/1.0"})
        with urlopen(request, timeout=30) as response:
            data = response.read()
        if not data.startswith(b"\xff\xd8"):
            raise ValueError(f"Invalid JPEG: {name}")
        (target / f"{name}.jpg").write_bytes(data)
        print(f"{name}: {len(data)} bytes", flush=True)


if __name__ == "__main__":
    main()
