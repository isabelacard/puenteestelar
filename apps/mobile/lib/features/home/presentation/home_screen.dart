import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../data/health_repository.dart';
import '../data/realtime_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final healthAsync = ref.watch(healthStatusProvider);
    final realtime = ref.watch(realtimeProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Puente Estelar'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HealthCard(
                healthAsync: healthAsync,
                onRefresh: () => ref.invalidate(healthStatusProvider),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Realtime (Cloudflare Durable Objects)',
                              style: theme.textTheme.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Chip(label: Text(realtime.status.name)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'WS: ${Env.wsUri('lobby')}',
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (realtime.errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          realtime.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed:
                                realtime.status ==
                                        RealtimeConnectionState.connected
                                    ? null
                                    : () => ref
                                        .read(realtimeProvider.notifier)
                                        .connect(),
                            child: const Text('Conectar'),
                          ),
                          OutlinedButton(
                            onPressed:
                                realtime.status ==
                                        RealtimeConnectionState.connected
                                    ? () => ref
                                        .read(realtimeProvider.notifier)
                                        .disconnect()
                                    : null,
                            child: const Text('Desconectar'),
                          ),
                          FilledButton.tonal(
                            onPressed:
                                realtime.status ==
                                        RealtimeConnectionState.connected
                                    ? () => ref
                                        .read(realtimeProvider.notifier)
                                        .sendPing()
                                    : null,
                            child: const Text('Enviar Ping'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              decoration: const InputDecoration(
                                labelText: 'Mensaje de prueba',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              onSubmitted: (_) => _sendCurrentMessage(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed:
                                realtime.status ==
                                        RealtimeConnectionState.connected
                                    ? _sendCurrentMessage
                                    : null,
                            icon: const Icon(Icons.send),
                            tooltip: 'Enviar',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text('Eventos en vivo:'),
                      const SizedBox(height: 8),
                      if (realtime.events.isEmpty)
                        Text(
                          'Sin eventos aún.',
                          style: theme.textTheme.bodySmall,
                        )
                      else
                        ...realtime.events.map(
                          (event) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: SelectableText(
                              event,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _sendCurrentMessage() {
    ref.read(realtimeProvider.notifier).sendMessage(_messageController.text);
    _messageController.clear();
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({
    required this.healthAsync,
    required this.onRefresh,
  });

  final AsyncValue<HealthStatus> healthAsync;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'API Health (Hono + D1)',
                    style: theme.textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Reintentar',
                ),
              ],
            ),
            Text(
              'URL: ${Env.apiUrl}/api/health',
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            healthAsync.when(
              data: (health) => Text(
                'Estado: ${health.status} | D1: ${health.db} | Runtime: ${health.runtime}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: health.isHealthy
                      ? Colors.green.shade700
                      : theme.colorScheme.error,
                ),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text(
                'Error de conexión: $err',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
