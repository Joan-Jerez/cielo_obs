import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/models/observacion.dart';

class ObservacionCard extends StatelessWidget {
  final Observacion obs;
  final VoidCallback onTap;

  const ObservacionCard({
    super.key,
    required this.obs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fecha = obs.fechaHora.length >= 16
        ? obs.fechaHora.substring(0, 16).replaceAll('T', '  ')
        : obs.fechaHora;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Emoji de categoría
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: Text(obs.categoriaEmoji,
                    style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              // Info principal
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      obs.titulo,
                      style: Theme.of(context).textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      obs.categoria,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(fecha,
                            style: Theme.of(context).textTheme.bodySmall),
                        if (obs.fotoPath != null) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.photo_camera,
                              size: 13, color: Colors.white54),
                        ],
                        if (obs.audioPath != null) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.mic,
                              size: 13, color: Colors.white54),
                        ],
                      ],
                    ),
                    if (obs.ubicacionTexto != null &&
                        obs.ubicacionTexto!.isNotEmpty)
                      Text(
                        obs.ubicacionTexto!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white54,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              // Thumbnail de foto
              if (obs.fotoPath != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(
                      File(obs.fotoPath!),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const SizedBox(width: 56, height: 56),
                    ),
                  ),
                ),
              const Icon(Icons.chevron_right, color: Colors.white38),
            ],
          ),
        ),
      ),
    );
  }
}
