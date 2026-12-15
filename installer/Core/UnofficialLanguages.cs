using System.Text;

namespace CivVIAccessInstaller.Core;

internal static class UnofficialLanguages
{
    private const string Begin = "-- BEGIN CAI cs_CZ registration";
    private const string End = "-- END CAI cs_CZ registration";
    private static readonly Encoding Utf8 = new UTF8Encoding(false, true);

    private static string Database(GameLayout layout) =>
        Path.Combine(layout.Root, "Base", "Assets", "Text", "LocalizationDatabase_Data.sql");

    private static string Block(string newline)
    {
        using var stream = typeof(UnofficialLanguages).Assembly.GetManifestResourceStream("languages.sql")
            ?? throw new InvalidOperationException("The installer is missing the Czech registration data.");
        using var reader = new StreamReader(stream, Utf8);
        var sql = reader.ReadToEnd().Trim().ReplaceLineEndings(newline);
        return string.Join(newline, "", Begin, sql, End, "");
    }

    public static bool Register(GameLayout layout) => Update(Database(layout), register: true);

    public static void Unregister(GameLayout layout)
    {
        var path = Database(layout);
        if (File.Exists(path)) Update(path, register: false);
    }

    private static bool Update(string path, bool register)
    {
        // Decode bytes directly so a UTF-8 BOM survives a round trip.
        var original = Utf8.GetString(File.ReadAllBytes(path));
        var start = original.IndexOf(Begin, StringComparison.Ordinal);
        string updated;
        if (start >= 0 || original.Contains(End))
        {
            // The leading and trailing newlines belong to our block. Never
            // replace the whole file with a backup after a game update.
            var newline = original.Contains(Begin + "\r\n") ? "\r\n" : "\n";
            var block = Block(newline);
            var index = original.IndexOf(block, StringComparison.Ordinal);
            if (index < 0 || start != original.LastIndexOf(Begin, StringComparison.Ordinal) ||
                original.IndexOf(End, StringComparison.Ordinal) != original.LastIndexOf(End, StringComparison.Ordinal))
                throw new InvalidDataException($"The Czech registration block in {path} is incomplete, modified or duplicated. Review it before continuing.");
            if (register) return false;
            updated = original.Remove(index, block.Length);
        }
        else
        {
            if (!register) return false;
            if (original.Contains("cs_CZ", StringComparison.OrdinalIgnoreCase))
                throw new InvalidDataException("Another Czech registration already exists. The installer left it unchanged.");
            if (!original.Contains("\"Languages\"") || !original.Contains("'en_US'"))
                throw new InvalidDataException($"Unrecognized localization data in {path}.");
            updated = original + Block(original.Contains("\r\n") ? "\r\n" : "\n");
        }

        var temporary = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temporary, updated, Utf8);
            var backup = path + ".cai-backup";
            if (register && !File.Exists(backup)) File.Copy(path, backup);
            File.Replace(temporary, path, null);
        }
        finally
        {
            File.Delete(temporary);
        }
        return true;
    }
}
