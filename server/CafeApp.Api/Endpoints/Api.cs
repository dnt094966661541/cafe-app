using System.Security.Claims;

namespace CafeApp.Api.Endpoints;

public static class Api
{
    /// <summary>Lỗi trả về dạng { "message": "..." } để ứng dụng hiển thị cho người dùng.</summary>
    public static IResult Error(int status, string message) =>
        Results.Json(new { message }, statusCode: status);

    public static int CurrentUserId(this ClaimsPrincipal user) =>
        int.TryParse(user.FindFirst("sub")?.Value, out var id) ? id : 0;
}
