import 'package:flutter/material.dart' hide ConnectionState;
import 'package:omnipad_shared/omnipad_shared.dart';

import '../controllers/gamepad_controller.dart';
import '../core/theme.dart';
import '../networking/transport_channel.dart';

/// LAN auto-discovery, manual IP entry, and 6-digit pairing screen.
class PairingScreen extends StatefulWidget {
  const PairingScreen({super.key, required this.controller});

  final GamepadController controller;

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  late final TextEditingController _ipController;
  final TextEditingController _codeController = TextEditingController();
  List<DiscoveredHost> _hosts = [];
  bool _scanning = false;
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController(text: widget.controller.lastHostIp);
    _scan();
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    final found = await widget.controller.discoverHosts();
    if (!mounted) return;
    setState(() {
      _hosts = found;
      if (found.isNotEmpty) {
        _ipController.text = found.first.ipAddress;
      }
      _scanning = false;
    });
  }

  Future<void> _connect() async {
    setState(() => _connecting = true);
    final ok = await widget.controller.connect(
      hostIp: _ipController.text,
      pairingCode: _codeController.text,
      tcpPort: ProtocolConstants.tcpControlPort,
    );
    if (!mounted) return;
    setState(() => _connecting = false);
    if (ok) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _ipController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connect to Windows PC')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final isConnected =
              widget.controller.connectionState == ConnectionState.connected;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (isConnected)
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: OmniTheme.accentEmerald,
                    ),
                    title: Text(
                      'Connected to ${widget.controller.connectedHostName}',
                    ),
                    subtitle: Text(
                      'Latency: ${widget.controller.latencyMs} ms • Packets sent: ${widget.controller.packetsSent}',
                    ),
                    trailing: FilledButton(
                      onPressed: widget.controller.disconnect,
                      style: FilledButton.styleFrom(
                        backgroundColor: OmniTheme.accentRose,
                      ),
                      child: const Text('Disconnect'),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Discovered PCs on Wi-Fi LAN',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _scanning ? null : _scan,
                    icon: _scanning
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: const Text('Scan LAN'),
                  ),
                ],
              ),
              if (_hosts.isEmpty && !_scanning)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No hosts discovered automatically. Ensure OmniPad Desktop is running on the same Wi-Fi network, or enter the PC IP manually below.',
                    style: TextStyle(color: OmniTheme.textMuted),
                  ),
                ),
              for (final host in _hosts)
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.desktop_windows,
                      color: OmniTheme.accentCyan,
                    ),
                    title: Text(host.hostName),
                    subtitle: Text(
                      '${host.ipAddress} • Mode: ${host.activeMode.displayName}',
                    ),
                    trailing: const Text('Select'),
                    onTap: () => _ipController.text = host.ipAddress,
                  ),
                ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Pairing Credentials',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ipController,
                              decoration: const InputDecoration(
                                labelText: 'PC IP Address',
                                hintText: '192.168.1.100',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: '6-Digit Pairing Code',
                                hintText: 'Shown on Desktop Dashboard',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (widget.controller.lastError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          widget.controller.lastError!,
                          style: const TextStyle(color: OmniTheme.accentRose),
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _connecting ? null : _connect,
                        icon: _connecting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.link),
                        label: const Text('Pair & Connect'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
