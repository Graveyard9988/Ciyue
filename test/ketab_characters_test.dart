import "dart:convert";
import "dart:io";

import "package:ciyue/services/ocr_characters.dart";
import "package:crypto/crypto.dart";
import "package:test/test.dart";

void main() {
  test("Store Ketab v10 preserves the original 181 labels and final space", () {
    // Snapshot of Ciyue-Store/models/ketab-v10-inference.yml.
    final yaml = File("test/fixtures/ketab-v10-inference.yml")
        .readAsStringSync();
    final labels = ocrCharactersFromInferenceYaml(yaml);
    expect(labels, hasLength(181));
    expect(labels.first, " ");
    // Computed independently from the former alphabet.json and Store suffix.
    expect(
      sha256.convert(utf8.encode(ocrKeys(labels))).toString(),
      "05320d7f91c493157df95e0c34528a6b3022ce17bfbc58185ac17c398044a78a",
    );
  });
}
