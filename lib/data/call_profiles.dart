import '../models/planner_config.dart';

/// 调用画像预设。
///
/// 数值来源：
/// - OpenCode Go 典型：opencode.ai 页面用于计算 Go 限额的假设
///   （新输入 800 + 缓存输入 65,000 + 输出 250）。
/// - 其余按 2026 年 10 月公开的 coding agent 统计整理，
///   缓存率取整、输入取平均/中位量级，写入占比为保守估计。
class CallProfile {
  final String id;
  final String name;
  final String note;
  final double cacheHitRate;
  final double cacheWriteShare;
  final double inputPerRequest;
  final double outputPerRequest;
  final double peakShare;

  const CallProfile({
    required this.id,
    required this.name,
    required this.note,
    required this.cacheHitRate,
    required this.cacheWriteShare,
    required this.inputPerRequest,
    required this.outputPerRequest,
    this.peakShare = 0,
  });
}

const String kCustomProfileId = 'custom';

const List<CallProfile> kCallProfiles = [
  CallProfile(
    id: kDefaultProfileId,
    name: 'OpenCode Go 典型',
    note: 'opencode 限额假设：800 新输入 + 65,000 缓存 + 250 输出',
    cacheHitRate: kDefaultCacheHitRate,
    cacheWriteShare: 0,
    inputPerRequest: kDefaultInputPerRequest,
    outputPerRequest: kDefaultOutputPerRequest,
  ),
  CallProfile(
    id: 'opencode-actual',
    name: 'OpenCode 实测',
    note: '2026-10 缓存率 93.75%，平均输入约 95K，输出 250',
    cacheHitRate: 0.94,
    cacheWriteShare: 0.01,
    inputPerRequest: 95000,
    outputPerRequest: 250,
  ),
  CallProfile(
    id: 'claude-code',
    name: 'Claude Code 实测',
    note: '2026-10 缓存率 85.22%，平均输入约 84K，输出 300',
    cacheHitRate: 0.85,
    cacheWriteShare: 0.05,
    inputPerRequest: 84000,
    outputPerRequest: 300,
  ),
  CallProfile(
    id: 'long-context',
    name: '长上下文',
    note: '大仓库 / 长会话：输入 150K，缓存率 95%',
    cacheHitRate: 0.95,
    cacheWriteShare: 0.01,
    inputPerRequest: 150000,
    outputPerRequest: 300,
  ),
  CallProfile(
    id: 'chat',
    name: '轻量问答',
    note: '非 agent 场景：输入 4K，输出 600，缓存率 50%',
    cacheHitRate: 0.5,
    cacheWriteShare: 0,
    inputPerRequest: 4000,
    outputPerRequest: 600,
  ),
];

CallProfile? callProfileById(String id) {
  for (final profile in kCallProfiles) {
    if (profile.id == id) return profile;
  }
  return null;
}
