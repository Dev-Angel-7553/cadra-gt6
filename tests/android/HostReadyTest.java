// SPDX-License-Identifier: GPL-3.0-or-later
package dev.cadra.gt6;

import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

public class HostReadyTest {
    public static void main(String[] args) throws Exception {
        if (Gpu.guestHz(0, 120, true) != 120 || Gpu.guestHz(0, 120, false) != 60 ||
                Gpu.guestHz(90, 60, true) != 60 || Gpu.guestHz(30, 120, false) != 30 ||
                Gpu.guestHz(60, 120, true) != 60) throw new AssertionError("guest refresh selection");
        File log = File.createTempFile("cadra-gpu-", ".log");
        Process host = new ProcessBuilder("sleep", "30").start();
        try {
            try (FileOutputStream out = new FileOutputStream(log)) {
                out.write(new byte[17 * 4096 - 3]);
                out.write("gpu-host: listening on @test\n".getBytes(StandardCharsets.US_ASCII));
            }
            if (!Gpu.listens(host, log, 0, "@test")) throw new AssertionError("late marker missed");
            host.destroyForcibly().waitFor();
            if (Gpu.listens(host, log, 0, "@test")) throw new AssertionError("dead host accepted");
        } finally {
            host.destroyForcibly();
            Files.deleteIfExists(log.toPath());
        }
    }
}
