// SPDX-License-Identifier: GPL-3.0-or-later
package main

import (
	"fmt"
	"os"
	"path/filepath"

	"github.com/blacktop/go-plist"
)

// Called before boot, while guest preferences are offline. An existing explicit
// choice wins. Keep other keys, format and permissions on older Data volumes.
func ensureFramebufferPreference(root string) error {
	dir := filepath.Join(root, "private/var/Managed Preferences/mobile")
	path := filepath.Join(dir, ".GlobalPreferences.plist")
	doc := map[string]any{}
	format := plist.BinaryFormat
	mode := os.FileMode(0644)
	info, err := os.Lstat(path)
	switch {
	case err == nil:
		if !info.Mode().IsRegular() {
			return fmt.Errorf("unexpected preferences file type")
		}
		mode = info.Mode().Perm()
		data, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		format, err = plist.Unmarshal(data, &doc)
		if err != nil {
			return err
		}
		if doc == nil {
			return fmt.Errorf("expected preferences dictionary")
		}
		if _, exists := doc["CAEnableDeepFramebuffer"]; exists {
			return nil
		}
	case os.IsNotExist(err):
		if err := os.MkdirAll(dir, 0755); err != nil {
			return err
		}
	default:
		return err
	}
	doc["CAEnableDeepFramebuffer"] = false
	data, err := plist.Marshal(doc, format)
	if err != nil {
		return err
	}
	tmp, err := os.CreateTemp(dir, ".framebuffer-*")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	if _, err = tmp.Write(data); err == nil {
		err = tmp.Chmod(mode)
	}
	closeErr := tmp.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(tmp.Name(), path)
}
