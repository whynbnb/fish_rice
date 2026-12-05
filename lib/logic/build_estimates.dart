/// 用请求数粗略换算可完成的任务量。
class BuildTaskType {
  final String label;
  final int requests;
  final String note;

  const BuildTaskType({
    required this.label,
    required this.requests,
    required this.note,
  });
}

const List<BuildTaskType> kBuildTaskTypes = [
  BuildTaskType(label: '一次性编辑', requests: 1, note: '单文件小改'),
  BuildTaskType(label: '修 Bug', requests: 3, note: '定位 + 修复 + 验证'),
  BuildTaskType(label: '小 CLI', requests: 6, note: '端到端小工具'),
  BuildTaskType(label: '功能 PR', requests: 12, note: '多文件改动'),
  BuildTaskType(label: '周末项目', requests: 24, note: '从零搭一个原型'),
];

class BuildEstimate {
  final BuildTaskType type;
  final double count;

  const BuildEstimate({required this.type, required this.count});
}

List<BuildEstimate> buildEstimates(double totalRequests) {
  final requests = totalRequests < 0 ? 0.0 : totalRequests;
  return [
    for (final type in kBuildTaskTypes)
      BuildEstimate(type: type, count: requests / type.requests),
  ];
}
