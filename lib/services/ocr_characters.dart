import "package:yaml/yaml.dart";

List<String> ocrCharactersFromInferenceYaml(String content) {
  final document = loadYaml(content);
  if (document is! Map) return const [];
  final postProcess = document["PostProcess"];
  if (postProcess is! Map) return const [];
  final characters = postProcess["character_dict"];
  if (characters is! List) return const [];
  return characters
      .map((character) => character?.toString() ?? "")
      .toList(growable: false);
}

// Keep leading spaces and duplicate labels. CTC uses positional indices.
String ocrKeys(List<String> characters) => "${characters.join("\n")}\n \n";
