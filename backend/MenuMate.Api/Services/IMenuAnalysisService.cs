using MenuMate.Api.Models.DTOs;

namespace MenuMate.Api.Services;

public interface IMenuAnalysisService
{
    Task<AnalyzeResponse> AnalyzeAsync(AnalyzeRequest request);
}
