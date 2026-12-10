// SPDX-License-Identifier: GPL-3.0-or-later
package dev.cadra.gt6;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class FirmwareTest {
    private static File stage(Path base, String name) throws IOException {
        Path path = Files.createDirectory(base.resolve(name));
        Files.createDirectories(path.resolve("sbin"));
        Files.createFile(path.resolve("sbin/launchd"));
        Files.createDirectories(path.resolve("private/var"));
        Files.createFile(path.resolve("private/var/.data-volume"));
        return path.toFile();
    }

    public static void main(String[] args) throws Exception {
        Path base = Files.createTempDirectory("cadra-firmware-");
        try {
            File root = Files.createDirectory(base.resolve("root")).toFile();
            Files.write(root.toPath().resolve("existing"), new byte[]{42});
            File staged = stage(base, "root.new");
            FirmwareInstall.commitRoot(staged, root);
            File[] backups = base.toFile().listFiles((dir, name) -> name.startsWith("root.saved-"));
            if (backups == null || backups.length != 1 ||
                    Files.readAllBytes(backups[0].toPath().resolve("existing"))[0] != 42)
                throw new AssertionError("existing data was lost");
            if (!new File(root, "sbin/launchd").isFile()) throw new AssertionError("new root missing");
            File second = stage(base, "second");
            try {
                FirmwareInstall.commitRoot(second, root);
                throw new AssertionError("bootable root was overwritten");
            } catch (IOException expected) {
                if (!second.exists() || !root.exists()) throw new AssertionError("unexpected mutation");
            }
        } finally {
            try (java.util.stream.Stream<Path> paths = Files.walk(base)) {
                for (Path p : (Iterable<Path>)paths.sorted(java.util.Comparator.reverseOrder())::iterator)
                    Files.delete(p);
            }
        }
    }
}
