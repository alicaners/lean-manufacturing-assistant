/// A machine of the plant with the name of its line, to name the machines
/// in the active downtimes list. Read from `GET /api/factories/{id}/tree`.
class PlantMachine {
  const PlantMachine({
    required this.id,
    required this.name,
    required this.code,
    required this.lineName,
  });

  final String id;
  final String name;
  final String code;
  final String lineName;

  /// Every machine of the tree, by id.
  /// Throws [FormatException] if the tree does not have the expected shape.
  static Map<String, PlantMachine> mapFromTree(Object? json) {
    if (json case {'departments': final List<Object?> departments}) {
      return {
        for (final department in departments)
          if (department case {'lines': final List<Object?> lines})
            for (final line in lines)
              if (line case {
                'name': final String lineName,
                'machines': final List<Object?> machines,
              })
                for (final machine in machines)
                  if (machine case {
                    'id': final String id,
                    'name': final String name,
                    'code': final String code,
                  })
                    id: PlantMachine(
                      id: id,
                      name: name,
                      code: code,
                      lineName: lineName,
                    ),
      };
    }

    throw const FormatException('Unexpected plant tree.');
  }
}
