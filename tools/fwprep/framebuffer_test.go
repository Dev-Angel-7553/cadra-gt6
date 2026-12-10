// SPDX-License-Identifier: GPL-3.0-or-later
package main

import (
	"bytes"
	"os"
	"path/filepath"
	"testing"

	"github.com/blacktop/go-plist"
)

func TestFramebufferMigration(t *testing.T) {
	for _, format := range []int{plist.XMLFormat, plist.BinaryFormat} {
		root := t.TempDir()
		if err := ensureFramebufferPreference(root); err != nil {
			t.Fatal(err)
		}
		path := filepath.Join(root, "private/var/Managed Preferences/mobile/.GlobalPreferences.plist")
		for _, explicit := range []bool{false, true} {
			prefs := map[string]any{"unrelated": "CAEnableDeepFramebuffer"}
			if explicit {
				prefs["CAEnableDeepFramebuffer"] = true
			}
			old, err := plist.Marshal(prefs, format)
			if err != nil {
				t.Fatal(err)
			}
			if err := os.WriteFile(path, old, 0600); err != nil {
				t.Fatal(err)
			}
			if err := ensureFramebufferPreference(root); err != nil {
				t.Fatal(err)
			}
			fresh, err := os.ReadFile(path)
			if err != nil {
				t.Fatal(err)
			}
			var actual map[string]any
			got, err := plist.Unmarshal(fresh, &actual)
			if err != nil || got != format || actual["CAEnableDeepFramebuffer"] != explicit || actual["unrelated"] != prefs["unrelated"] {
				t.Fatalf("format=%d, prefs=%v, err=%v", got, actual, err)
			}
			if explicit && !bytes.Equal(old, fresh) {
				t.Fatal("explicit preference rewritten")
			}
			if err := ensureFramebufferPreference(root); err != nil {
				t.Fatal(err)
			}
			again, err := os.ReadFile(path)
			if err != nil || !bytes.Equal(again, fresh) {
				t.Fatal("repeated migration rewrote preferences")
			}
		}
		if err := os.WriteFile(path, []byte("broken"), 0600); err != nil {
			t.Fatal(err)
		}
		if ensureFramebufferPreference(root) == nil {
			t.Fatal("invalid input accepted")
		}
		data, err := os.ReadFile(path)
		if err != nil || string(data) != "broken" {
			t.Fatal("invalid input changed")
		}
	}
}
