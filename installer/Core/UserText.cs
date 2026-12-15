using System.Text;

namespace CivVIAccessInstaller.Core;

internal static class UserText
{
    // Decode bytes directly to preserve a pre-existing UTF-8 BOM and line endings.
    private static readonly Encoding Utf8 = new UTF8Encoding(false, true);

    public static string ReadPackage(string root)
    {
        var path = Path.Combine(root, "Text", GameLayout.LanguageFile);
        var sql = File.Exists(path) ? File.ReadAllText(path, Utf8) : null;
        if (string.IsNullOrWhiteSpace(sql))
            throw new InvalidDataException($"The release archive is missing Text/{GameLayout.LanguageFile}.");
        return sql;
    }

    public static string? Install(string path, string sql, string? previous)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        var original = File.Exists(path) ? Utf8.GetString(File.ReadAllBytes(path)) : "";
        // Only replace text we installed. A manual registration belongs to the player.
        var index = string.IsNullOrEmpty(previous) ? -1 : original.IndexOf(previous, StringComparison.Ordinal);
        var remaining = original;
        if (index < 0)
        {
            if (original.Contains("cs_CZ", StringComparison.OrdinalIgnoreCase)) return null;
            index = original.Length;
        }
        else
        {
            remaining = original.Remove(index, previous!.Length);
        }
        var addition = index == 0 || original[index - 1] == '\n' ? sql : "\r\n" + sql;
        var updated = remaining.Insert(index, addition);
        if (updated != original) Write(path, updated);
        return addition;
    }

    public static void Remove(string path, string? installed)
    {
        if (string.IsNullOrEmpty(installed) || !File.Exists(path)) return;
        var original = Utf8.GetString(File.ReadAllBytes(path));
        var index = original.IndexOf(installed, StringComparison.Ordinal);
        if (index < 0) return;
        var remaining = original.Remove(index, installed.Length);
        if (remaining.Length == 0) File.Delete(path);
        else Write(path, remaining);
    }

    private static void Write(string path, string text)
    {
        var temporary = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temporary, text, Utf8);
            File.Move(temporary, path, overwrite: true);
        }
        finally
        {
            File.Delete(temporary);
        }
    }
}
