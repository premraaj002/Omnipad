/// Network ports, binary packet sizes, and protocol constants for OmniPad.
abstract final class ProtocolConstants {
  static const int protocolVersion = 1;

  static const int udpInputPort = 47200;
  static const int udpDiscoveryPort = 47201;
  static const int tcpControlPort = 47202;

  static const int inputPacketMagic = 0x4F50; // 'OP'
  static const int hapticPacketMagic = 0x4F48; // 'OH'

  static const int inputPacketSize = 32;
  static const int hapticPacketSize = 20;

  static const String discoveryRequestMagic = 'OMNIPAD_DISCOVER_V1';
  static const String discoveryResponseMagic = 'OMNIPAD_HOST_V1';

  static const int defaultPollingRateHz = 120;
  static const int heartbeatIntervalMs = 2000;
  static const int connectionTimeoutMs = 6000;
}
