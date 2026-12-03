using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork.ValueObjects;

public class FileMetadata : ValueObject
{
    private FileMetadata() { }

    public FileMetadata(string fileName, string fileExtension, long fileSize, string filePath)
    {
        FileName = fileName;
        FileExtension = fileExtension;
        FileSize = fileSize;
        FilePath = filePath;
    }

    public string FileName { get; private set; } = string.Empty;
    public string FileExtension { get; private set; } = string.Empty;
    public long FileSize { get; private set; }
    public string FilePath { get; private set; } = string.Empty;

    protected override IEnumerable<object?> GetEqualityComponents()
    {
        yield return FileName;
        yield return FileExtension;
        yield return FileSize;
        yield return FilePath;
    }
}
