/// Built-in cities for manual location, so the app works without GPS or internet.
class City {
  const City(this.name, this.country, this.lat, this.lng);
  final String name;
  final String country;
  final double lat;
  final double lng;

  String get label => '$name, $country';
}

const cities = <City>[
  // Bangladesh: divisional cities and other large towns.
  City('Dhaka', 'Bangladesh', 23.8103, 90.4125),
  City('Chattogram', 'Bangladesh', 22.3569, 91.7832),
  City('Khulna', 'Bangladesh', 22.8456, 89.5403),
  City('Rajshahi', 'Bangladesh', 24.3745, 88.6042),
  City('Sylhet', 'Bangladesh', 24.8949, 91.8687),
  City('Barishal', 'Bangladesh', 22.7010, 90.3535),
  City('Rangpur', 'Bangladesh', 25.7439, 89.2752),
  City('Mymensingh', 'Bangladesh', 24.7471, 90.4203),
  City('Cumilla', 'Bangladesh', 23.4607, 91.1809),
  City('Gazipur', 'Bangladesh', 23.9999, 90.4203),
  City('Narayanganj', 'Bangladesh', 23.6238, 90.5000),
  City("Cox's Bazar", 'Bangladesh', 21.4272, 92.0058),
  City('Bogura', 'Bangladesh', 24.8465, 89.3773),
  City('Jessore', 'Bangladesh', 23.1664, 89.2081),
  City('Dinajpur', 'Bangladesh', 25.6217, 88.6355),
  City('Tangail', 'Bangladesh', 24.2513, 89.9167),
  City('Noakhali', 'Bangladesh', 22.8696, 91.0995),
  City('Feni', 'Bangladesh', 23.0159, 91.3976),
  City('Kushtia', 'Bangladesh', 23.9013, 89.1205),
  City('Pabna', 'Bangladesh', 24.0064, 89.2372),
  // South Asia
  City('Kolkata', 'India', 22.5726, 88.3639),
  City('Delhi', 'India', 28.6139, 77.2090),
  City('Mumbai', 'India', 19.0760, 72.8777),
  City('Karachi', 'Pakistan', 24.8607, 67.0011),
  City('Lahore', 'Pakistan', 31.5204, 74.3587),
  City('Islamabad', 'Pakistan', 33.6844, 73.0479),
  City('Kathmandu', 'Nepal', 27.7172, 85.3240),
  City('Colombo', 'Sri Lanka', 6.9271, 79.8612),
  // Middle East
  City('Makkah', 'Saudi Arabia', 21.4225, 39.8262),
  City('Madinah', 'Saudi Arabia', 24.4672, 39.6111),
  City('Riyadh', 'Saudi Arabia', 24.7136, 46.6753),
  City('Jeddah', 'Saudi Arabia', 21.4858, 39.1925),
  City('Dubai', 'UAE', 25.2048, 55.2708),
  City('Abu Dhabi', 'UAE', 24.4539, 54.3773),
  City('Doha', 'Qatar', 25.2854, 51.5310),
  City('Kuwait City', 'Kuwait', 29.3759, 47.9774),
  City('Muscat', 'Oman', 23.5880, 58.3829),
  City('Manama', 'Bahrain', 26.2285, 50.5860),
  City('Istanbul', 'Turkey', 41.0082, 28.9784),
  City('Cairo', 'Egypt', 30.0444, 31.2357),
  // South-East Asia
  City('Kuala Lumpur', 'Malaysia', 3.1390, 101.6869),
  City('Singapore', 'Singapore', 1.3521, 103.8198),
  City('Jakarta', 'Indonesia', -6.2088, 106.8456),
  // Europe
  City('London', 'United Kingdom', 51.5074, -0.1278),
  City('Birmingham', 'United Kingdom', 52.4862, -1.8904),
  City('Manchester', 'United Kingdom', 53.4808, -2.2426),
  City('Paris', 'France', 48.8566, 2.3522),
  City('Berlin', 'Germany', 52.5200, 13.4050),
  City('Rome', 'Italy', 41.9028, 12.4964),
  City('Madrid', 'Spain', 40.4168, -3.7038),
  City('Stockholm', 'Sweden', 59.3293, 18.0686),
  // Americas
  City('New York', 'USA', 40.7128, -74.0060),
  City('Toronto', 'Canada', 43.6532, -79.3832),
  City('Los Angeles', 'USA', 34.0522, -118.2437),
  City('Chicago', 'USA', 41.8781, -87.6298),
  // Oceania
  City('Sydney', 'Australia', -33.8688, 151.2093),
  City('Melbourne', 'Australia', -37.8136, 144.9631),
];
