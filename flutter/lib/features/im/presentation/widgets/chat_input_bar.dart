import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.textOnlyMode,
    required this.canSend,
    required this.isRecording,
    required this.recordingDuration,
    required this.onSendText,
    required this.onSendImage,
    required this.onSendVoice,
  });

  final TextEditingController controller;
  final bool textOnlyMode;
  final bool canSend;
  final bool isRecording;
  final Duration recordingDuration;
  final VoidCallback onSendText;
  final VoidCallback onSendImage;
  final VoidCallback onSendVoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: AppColors.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isRecording && !textOnlyMode)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.mic_rounded, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '录音中 ${_formatDuration(recordingDuration)}，再次点击麦克风发送',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (!textOnlyMode) ...[
                    IconButton(
                      tooltip: isRecording ? '结束录音' : '开始录音',
                      onPressed: onSendVoice,
                      icon: Icon(
                        isRecording
                            ? Icons.stop_rounded
                            : Icons.mic_none_rounded,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: TextField(
                          controller: controller,
                          enabled: !isRecording,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => onSendText(),
                          decoration: const InputDecoration(
                            hintText: '消息...',
                            border: InputBorder.none,
                            filled: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (textOnlyMode)
                    FilledButton(
                      onPressed: canSend ? onSendText : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('发送'),
                    )
                  else if (canSend && !isRecording)
                    FilledButton(
                      onPressed: onSendText,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('发送'),
                    )
                  else ...[
                    IconButton(
                      tooltip: '表情',
                      onPressed: isRecording ? null : () {},
                      icon: const Icon(
                        Icons.sentiment_satisfied_outlined,
                        size: 28,
                      ),
                    ),
                    IconButton(
                      tooltip: '更多',
                      onPressed: isRecording ? null : onSendImage,
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 28,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
