class DestinationPhoto {
  const DestinationPhoto(this.asset, this.credit, this.source);
  final String asset;
  final String credit;
  final String source;
}

const destinationPhotos = {
  'raja-ampat': DestinationPhoto(
    'assets/images/raja-ampat.jpg',
    'Rolandandika • CC BY-SA 4.0',
    'https://commons.wikimedia.org/wiki/File:Piaynemo_Raja_Ampat.jpg',
  ),
  'bromo': DestinationPhoto(
    'assets/images/bromo.jpg',
    'Hector Sevillano • CC BY 2.0',
    'https://commons.wikimedia.org/wiki/File:Mount_Bromo_wide_panorama.jpg',
  ),
  'ubud': DestinationPhoto(
    'assets/images/ubud.jpg',
    'Rarioj • Public domain',
    'https://commons.wikimedia.org/wiki/File:Rice_Terrace_in_Ubud.jpg',
  ),
};
