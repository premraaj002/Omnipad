import 'package:flutter/material.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../core/theme.dart';
import '../services/desktop_receiver_service.dart';
import '../virtual_controller/virtual_controller_driver.dart';

/// Main Windows Desktop Dashboard for OmniPad Receiver.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.service});

  final DesktopReceiverService service;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final svc = widget.service;
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                backgroundColor: DesktopTheme.surface,
                selectedIndex: _selectedTab,
                onDestinationSelected: (i) => setState(() => _selectedTab = i),
                labelType: NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              DesktopTheme.accentCyan,
                              DesktopTheme.accentViolet,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.sports_esports,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'OmniPad',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard),
                    label: Text('Overview'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.gamepad_outlined),
                    selectedIcon: Icon(Icons.gamepad),
                    label: Text('Visualizer'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.vibration_outlined),
                    selectedIcon: Icon(Icons.vibration),
                    label: Text('Gyro & Rumble'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_ethernet),
                    selectedIcon: Icon(Icons.settings_ethernet),
                    label: Text('Network'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.terminal),
                    selectedIcon: Icon(Icons.terminal),
                    label: Text('Logs'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1, color: DesktopTheme.border),
              Expanded(
                child: Column(
                  children: [
                    _TopStatusBar(service: svc),
                    Expanded(
                      child: switch (_selectedTab) {
                        0 => _OverviewTab(service: svc),
                        1 => _VisualizerTab(service: svc),
                        2 => _GyroRumbleTab(service: svc),
                        3 => _NetworkProfilesTab(service: svc),
                        _ => _LogsTab(service: svc),
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopStatusBar extends StatelessWidget {
  const _TopStatusBar({required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    final driverOk = service.driverStatus == VirtualDriverStatus.pluggedIn ||
        service.driverStatus == VirtualDriverStatus.ready;
    final driverColor =
        driverOk ? DesktopTheme.accentEmerald : DesktopTheme.accentAmber;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: DesktopTheme.surface,
        border: Border(bottom: BorderSide(color: DesktopTheme.border)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              _StatusPill(
                color: service.isClientConnected
                    ? DesktopTheme.accentEmerald
                    : DesktopTheme.accentRose,
                text: service.isClientConnected
                    ? 'Connected: ${service.connectedDeviceName} (${service.connectedIp}) • ${service.clientBattery}%'
                    : 'Waiting for Mobile Device',
              ),
              _StatusPill(
                color: driverColor,
                text: switch (service.driverStatus) {
                  VirtualDriverStatus.pluggedIn =>
                    'ViGEmBus: ${service.mode.displayName} Active',
                  VirtualDriverStatus.ready => 'ViGEmBus: Ready',
                  VirtualDriverStatus.error => 'ViGEmBus: Driver Error',
                  _ => 'ViGEmBus: Not Installed',
                },
              ),
            ],
          ),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<ControllerMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ControllerMode.xbox360,
                    label: Text('Xbox 360'),
                  ),
                  ButtonSegment(
                    value: ControllerMode.dualShock4,
                    label: Text('PlayStation (DS4)'),
                  ),
                ],
                selected: {service.mode},
                onSelectionChanged: (s) => service.setMode(s.first),
              ),
              Text(
                '${service.packetsPerSecond} pkt/s • Loss ${service.packetLossPercent.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 12,
                  color: DesktopTheme.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (service.driverStatus == VirtualDriverStatus.driverNotInstalled ||
            service.driverStatus == VirtualDriverStatus.error)
          Card(
            color: DesktopTheme.accentAmber.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: DesktopTheme.accentAmber,
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ViGEmBus Virtual Controller Driver Required for Windows Games',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: DesktopTheme.accentAmber,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          service.driverError ??
                              'Install ViGEmBus v1.22.0 (Administrator required once) so Windows games recognize Xbox 360 & DualShock 4 virtual controllers.',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Device Pairing',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Enter this 6-digit pairing code in the OmniPad Android app:',
                        style: TextStyle(color: DesktopTheme.textMuted),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: DesktopTheme.bgDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: DesktopTheme.accentCyan),
                        ),
                        child: SelectableText(
                          service.pairingCode,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 8,
                            color: DesktopTheme.accentCyan,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: service.regeneratePairingCode,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Regenerate Code'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Local Network Addresses',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final ip in service.localIps)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: SelectableText(
                            'IPv4: $ip',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: DesktopTheme.accentEmerald,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        'TCP Control Port: ${service.tcpPort} • UDP Input Port: ${service.udpPort}',
                        style: const TextStyle(color: DesktopTheme.textMuted),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Total Packets: ${service.packetsReceived} • Dropped: ${service.packetsDropped}',
                        style: const TextStyle(color: DesktopTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _VisualizerTab extends StatelessWidget {
  const _VisualizerTab({required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    final s = service.liveState;
    final mapping = service.mapping;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Live Controller Visualizer (${service.mode.displayName})',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: service.pulseVirtualControllerTest,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Test Virtual Input'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _StickGauge(
                      label: mapping.leftStickLabel,
                      x: s.leftStickX,
                      y: s.leftStickY,
                    ),
                    const SizedBox(width: 24),
                    _StickGauge(
                      label: mapping.rightStickLabel,
                      x: s.rightStickX,
                      y: s.rightStickY,
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${mapping.leftTriggerLabel}: ${(s.leftTrigger * 100).toStringAsFixed(0)}%',
                          ),
                          LinearProgressIndicator(value: s.leftTrigger),
                          const SizedBox(height: 14),
                          Text(
                            '${mapping.rightTriggerLabel}: ${(s.rightTrigger * 100).toStringAsFixed(0)}%',
                          ),
                          LinearProgressIndicator(value: s.rightTrigger),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Buttons',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final bit in GamepadButton.allButtons)
                      Chip(
                        backgroundColor: s.isPressed(bit)
                            ? DesktopTheme.accentCyan
                            : DesktopTheme.surfaceElevated,
                        label: Text(
                          mapping.descriptorFor(bit).label,
                          style: TextStyle(
                            color: s.isPressed(bit)
                                ? Colors.black
                                : DesktopTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StickGauge extends StatelessWidget {
  const _StickGauge({
    required this.label,
    required this.x,
    required this.y,
  });

  final String label;
  final double x;
  final double y;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: DesktopTheme.bgDark,
            border: Border.all(color: DesktopTheme.border, width: 2),
          ),
          child: Center(
            child: Transform.translate(
              offset: Offset(x * 36, -y * 36),
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: DesktopTheme.accentCyan,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$label (${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})',
          style: const TextStyle(fontSize: 12, color: DesktopTheme.textMuted),
        ),
      ],
    );
  }
}

class _GyroRumbleTab extends StatelessWidget {
  const _GyroRumbleTab({required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    final s = service.liveState;
    final rumble = service.lastRumble;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gyroscope Monitor',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  s.gyroActive
                      ? 'Gyroscope Streaming ACTIVE on Mobile Device'
                      : 'Gyroscope Streaming Inactive (enable on Mobile HUD)',
                  style: TextStyle(
                    color: s.gyroActive
                        ? DesktopTheme.accentEmerald
                        : DesktopTheme.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Right Stick Output: (${s.rightStickX.toStringAsFixed(3)}, ${s.rightStickY.toStringAsFixed(3)})',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bidirectional Vibration & Rumble Tester',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  rumble == null
                      ? 'No rumble event sent/received yet.'
                      : 'Last Rumble: Large=${rumble.largeMotor}, Small=${rumble.smallMotor}, Pattern=${rumble.pattern.label}',
                  style: const TextStyle(color: DesktopTheme.textMuted),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => service.sendTestRumble(
                        largeMotor: 90,
                        smallMotor: 90,
                        pattern: HapticPattern.light,
                      ),
                      icon: const Icon(Icons.vibration),
                      label: const Text('Test Light'),
                    ),
                    FilledButton.icon(
                      onPressed: () => service.sendTestRumble(
                        largeMotor: 170,
                        smallMotor: 140,
                        pattern: HapticPattern.medium,
                      ),
                      icon: const Icon(Icons.vibration),
                      label: const Text('Test Medium'),
                    ),
                    FilledButton.icon(
                      onPressed: () => service.sendTestRumble(
                        largeMotor: 255,
                        smallMotor: 255,
                        pattern: HapticPattern.strong,
                      ),
                      icon: const Icon(Icons.vibration),
                      label: const Text('Test Strong'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => service.sendTestRumble(
                        largeMotor: 220,
                        smallMotor: 180,
                        pattern: HapticPattern.pulse,
                      ),
                      icon: const Icon(Icons.graphic_eq),
                      label: const Text('Test Double Pulse'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NetworkProfilesTab extends StatelessWidget {
  const _NetworkProfilesTab({required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Network Configuration',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Receiver Running: ${service.isRunning}'),
                Text('TCP Control Port: ${service.tcpPort}'),
                Text('UDP Input/Haptic Port: ${service.udpPort}'),
                Text(
                  'UDP Discovery Port: ${ProtocolConstants.udpDiscoveryPort}',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton(
                      onPressed: service.isRunning
                          ? service.stopReceiver
                          : service.startReceiver,
                      child: Text(
                        service.isRunning ? 'Stop Receiver' : 'Start Receiver',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saved Desktop Profiles',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                for (final p in service.profiles)
                  ListTile(
                    leading: const Icon(Icons.tune),
                    title: Text(p.name),
                    subtitle: Text('Mode: ${p.mode.displayName}'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LogsTab extends StatelessWidget {
  const _LogsTab({required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Card(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Text(
                    'Diagnostic Logs',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: service.clearLogs,
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Clear'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: service.logs.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: SelectableText(
                    service.logs[i],
                    style: const TextStyle(
                      fontFamily: 'Consolas',
                      fontSize: 12,
                      color: DesktopTheme.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
