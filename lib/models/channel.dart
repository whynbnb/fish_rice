class Channel {
  final String id;
  final String name;
  final bool builtIn;

  const Channel({
    required this.id,
    required this.name,
    this.builtIn = false,
  });

  Channel copyWith({String? id, String? name, bool? builtIn}) => Channel(
        id: id ?? this.id,
        name: name ?? this.name,
        builtIn: builtIn ?? this.builtIn,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'builtIn': builtIn,
      };

  factory Channel.fromJson(Map<String, dynamic> json) => Channel(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '未命名渠道').toString(),
        builtIn: json['builtIn'] == true,
      );
}

const String kDefaultChannelId = 'opencode-go';

const List<Channel> kDefaultChannels = [
  Channel(
    id: kDefaultChannelId,
    name: 'OpenCode Go',
    builtIn: true,
  ),
];

List<Channel> defaultChannelCopy() => [
      for (final channel in kDefaultChannels) channel,
    ];
