using System.Security.Claims;
using System.Text;
using CafeApp.Api.Data;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace CafeApp.Api.Services;

/// <summary>Tạo JWT cho người dùng đã đăng nhập.</summary>
public class TokenService
{
    private readonly SymmetricSecurityKey _key;
    private readonly string _issuer;
    private readonly string _audience;
    private readonly int _days;

    public TokenService(IConfiguration config)
    {
        var jwt = config.GetSection("Jwt");
        var secret = jwt["Key"] ?? throw new InvalidOperationException("Thiếu Jwt:Key");
        _key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secret));
        _issuer = jwt["Issuer"] ?? "CafeApp.Api";
        _audience = jwt["Audience"] ?? "CafeApp.Mobile";
        _days = int.TryParse(jwt["ExpireDays"], out var d) ? d : 30;
    }

    public string Create(User user)
    {
        var descriptor = new SecurityTokenDescriptor
        {
            Subject = new ClaimsIdentity(new[]
            {
                new Claim("sub", user.Id.ToString()),
                new Claim("phone", user.Phone),
                new Claim("role", user.Role),
            }),
            Expires = DateTime.UtcNow.AddDays(_days),
            Issuer = _issuer,
            Audience = _audience,
            SigningCredentials = new SigningCredentials(_key, SecurityAlgorithms.HmacSha256),
        };
        return new JsonWebTokenHandler().CreateToken(descriptor);
    }
}
