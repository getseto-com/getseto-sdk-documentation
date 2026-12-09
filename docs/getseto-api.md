# GetSetO API

Call the GetSetO API from your backend to check an application's status or request a short-lived token for SDK login. Use the HTTPS base URL GetSetO provided for your environment.

| Credential | Where it belongs |
|---|---|
| SDK API key | Set `GetsetoKycConfig.apiKey` in your Flutter app. |
| Tenant API Key | Keep this key on your backend and send it in the `ApiKey` header on GetSetO API requests. |
| Secret Key | Keep this key on your backend. Use it to encrypt requests to both endpoints and decrypt the status response. |

Store your backend credentials in a secrets manager. Limit access to the applicant data and tokens returned by these endpoints. Keep credentials, tokens, encrypted request bodies and applicant data out of your logs.

## Encryption and request format

Send `Content-Type: application/json` to both endpoints. Each request wraps the encrypted payload in a JSON object with a `Data` string. Use the field names and casing shown in the examples, including inside the encrypted payload.

1. Serialize the endpoint's inner payload as UTF-8 JSON.
2. Convert the issued Secret Key to UTF-8 bytes. AES-256 requires exactly **32 bytes**. A string with 32 characters can encode to a different byte length. Use the issued key bytes directly.
3. Generate a fresh random 16-byte initialization vector (IV). Encrypt the JSON with AES-256-CBC and PKCS#7 padding.
4. Concatenate the IV followed by the ciphertext, Base64-encode the combined bytes and send `{"Data":"<base64>"}`.

For a successful status response, Base64-decode `Data`, take the first 16 bytes as the IV, decrypt the remainder with the same key and padding, then parse the UTF-8 JSON. The access-token endpoint returns plain JSON over HTTPS. Handle HTTP errors before decrypting or parsing a success response.

## Application status

```http
POST /api/tenant-api/status
Content-Type: application/json
ApiKey: YOUR_TENANT_API_KEY
```

Encrypt the following inner payload. `Data` contains the positive numeric Application ID **as a string**. You can capture this ID in the SDK's `onComplete` callback. Your backend should authorize the caller to view the requested application before querying its status.

```json
{"Data":"12345"}
```

HTTP 200 returns an encrypted envelope.

```json
{"Data":"<base64 IV and ciphertext>"}
```

After decryption, you get JSON like the following.

```json
{
  "ApplicationStatus": "ReviewPending",
  "LastStageCompleted": "IPV",
  "Mobile": "9000000000",
  "Email": "applicant@example.com"
}
```

`ApplicationStatus` is the current application status. `LastStageCompleted` identifies the last recorded stage. `Mobile` and `Email` are applicant contact fields.

| `ApplicationStatus` | Meaning |
|---|---|
| `Pending` | Application in progress. |
| `ReviewPending` | Submitted and awaiting review. |
| `Assigned` | Assigned for review. |
| `OnHold` | On hold. |
| `Approved` | Approved. |
| `Rejected` | Rejected. |
| `Cancelled` | Cancelled. |
| `ApprovedCancelled` | Approved previously and later cancelled. |

Treat unfamiliar status values as unknown until you confirm their meaning. After the applicant reaches the SDK completion screen, use this endpoint to check the current approval status.

## Access token

```http
POST /api/tenant-api/access-token
Content-Type: application/json
ApiKey: YOUR_TENANT_API_KEY
```

Verify the applicant's identity through your own authentication system, for example with a mobile OTP. Authenticate and authorize the token request using that verified session. On your backend, use the mobile number verified in the session and the relationship, source and client code the applicant is authorized to use.

Encrypt an inner payload like this one.

```json
{
  "Mobile": "9000000000",
  "MobileRelationshipId": 1,
  "ClientCode": "",
  "Source": 1
}
```

| Field | Requirement |
|---|---|
| `Mobile` | The verified 10-digit number, starting with 5, 6, 7, 8 or 9. Validate it in your backend. |
| `MobileRelationshipId` | Use the positive integer relationship ID provided to you by GetSetO. |
| `Source` | Choose a journey enabled for your account. Use `1` for standard KYC (the default if omitted) or `4` for modification. |
| `ClientCode` | Required for modification, up to 50 characters. Omit it or use an empty string for standard KYC. |

HTTP 200 returns plain JSON. The fields used for SDK integration are shown below. Your backend can ignore additional response fields.

```json
{
  "Token": "<short-lived GetSetO access token>",
  "Mobile": "9000000000",
  "MobileRelationshipId": 1,
  "ClientCode": "",
  "Source": 1,
  "AppExists": true
}
```

`Token` is a JWT that expires **120 seconds after issuance**. Request it immediately before launching the SDK. Return only the token and the identity and journey fields the SDK needs, and pass those fields through unchanged. Use `AppExists` if you need to know whether GetSetO found an application that the same applicant can resume for that journey. The SDK selects the next step when it validates the token. [Flutter access token login](flutter-integration.md#access-token-login)

## Errors

The GetSetO API returns errors as plain JSON. Use the HTTP status and `ErrorCode` to handle the error. If you contact GetSetO for help, include `ErrorState` when available.

```json
{
  "Message": "Invalid Application Id",
  "ErrorCode": 50002,
  "ErrorState": 2
}
```

| HTTP status | Error code | Meaning |
|---|---|---|
| 401 | `50009` | Your Tenant API Key is missing or invalid, or your GetSetO account is inactive. |
| 422 | `50001` | Request validation failed, such as a missing outer `Data` field or an invalid modification client code. |
| 422 | `50002` | The decrypted Application ID is invalid, the access-token relationship ID is missing or nonpositive, or a required value such as the modification client code is missing. |
| 400 | `50003` | An application eligible to resume already exists under a different mobile relationship ID. |
| 404 | `50005` | GetSetO could not find that Application ID for your account. |
| 500 | `50011` | Required GetSetO configuration is missing. Contact GetSetO. |
| 500 | Other, including `0` | Unexpected failure. An unreadable encrypted payload may also produce a generic error. Contact GetSetO if a verified request still fails. |

GetSetO uses HTTP 500 with `50013` when it reports a decryption error. For either a decryption error or a generic failure on an encrypted request, check the environment, key bytes and request encoding.

Check the mobile number format and verify that the applicant owns the number before requesting an access token. The API may return a general error for an invalid mobile number.

## C# backend example

Use this helper with .NET 6 or later. Set the `HttpClient` base address to your GetSetO HTTPS base URL, including any environment-specific path and a trailing `/`. Read your Tenant API Key and Secret Key from your backend's secret store.

```csharp
using System;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

public record Envelope(string Data);
public record ApplicationStatusResponse(
    string ApplicationStatus, string LastStageCompleted, string Mobile, string Email);
public record AccessTokenResponse(
    string Token, string Mobile, int MobileRelationshipId,
    string ClientCode, int Source, bool AppExists);

public sealed class GetSetoClient
{
    private readonly HttpClient _http;
    private readonly string _tenantApiKey;
    private readonly byte[] _key;

    public GetSetoClient(HttpClient http, string tenantApiKey, string secretKey)
    {
        _http = http;
        _tenantApiKey = tenantApiKey;
        _key = Encoding.UTF8.GetBytes(secretKey);
        if (_key.Length != 32)
            throw new ArgumentException("The Secret Key must encode to 32 bytes.");
    }

    public async Task<ApplicationStatusResponse> GetStatusAsync(
        int applicationId, CancellationToken ct)
    {
        var payload = new Envelope(applicationId.ToString(CultureInfo.InvariantCulture));
        var encrypted = await PostAsync<Envelope>("status", payload, ct);
        var bytes = Convert.FromBase64String(encrypted.Data);
        using var aes = Aes.Create();
        aes.Key = _key;
        var json = aes.DecryptCbc(bytes.AsSpan(16), bytes.AsSpan(0, 16), PaddingMode.PKCS7);
        return JsonSerializer.Deserialize<ApplicationStatusResponse>(json)
            ?? throw new InvalidDataException("GetSetO returned an empty status.");
    }

    public Task<AccessTokenResponse> GetAccessTokenAsync(
        string mobile, int relationshipId, string clientCode, int source, CancellationToken ct)
    {
        var payload = new
        {
            Mobile = mobile,
            MobileRelationshipId = relationshipId,
            ClientCode = clientCode,
            Source = source
        };
        return PostAsync<AccessTokenResponse>("access-token", payload, ct);
    }

    private async Task<T> PostAsync<T>(string endpoint, object payload, CancellationToken ct)
        where T : class
    {
        using var aes = Aes.Create();
        aes.Key = _key;
        aes.GenerateIV();
        var ciphertext = aes.EncryptCbc(
            JsonSerializer.SerializeToUtf8Bytes(payload), aes.IV, PaddingMode.PKCS7);
        var data = Convert.ToBase64String(aes.IV.Concat(ciphertext).ToArray());

        using var request = new HttpRequestMessage(HttpMethod.Post, $"api/tenant-api/{endpoint}");
        request.Headers.Add("ApiKey", _tenantApiKey);
        request.Content = new StringContent(
            JsonSerializer.Serialize(new Envelope(data)), Encoding.UTF8, "application/json");
        using var response = await _http.SendAsync(request, ct);
        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<T>(cancellationToken: ct)
            ?? throw new InvalidDataException("GetSetO returned an empty response.");
    }
}
```

Call this controller action after the applicant signs in to your app. Configure your backend to validate the bearer token from that session. Implement `GetVerifiedKycIdentityAsync` using your identity service so it returns an identity only when the session proves mobile ownership and the applicant is authorized for the selected KYC journey. Resolve identity values from that session on your backend.

```csharp
[Authorize]
[HttpPost("/api/kyc/access-token")]
public async Task<IActionResult> GetKycAccessToken(CancellationToken ct)
{
    var identity = await _identityService.GetVerifiedKycIdentityAsync(User, ct);
    if (identity is null)
        return Forbid();

    var result = await _getSeto.GetAccessTokenAsync(
        identity.Mobile, identity.MobileRelationshipId,
        identity.ClientCode, identity.Source, ct);

    Response.Headers["Cache-Control"] = "no-store";
    return Ok(new
    {
        token = result.Token,
        mobile = result.Mobile,
        mobileRelationshipId = result.MobileRelationshipId,
        clientCode = result.ClientCode,
        source = result.Source
    });
}
```

Translate GetSetO API failures into errors your app can handle and sanitize your diagnostics. Use the response field names and casing shown here in your Flutter app. See the [Flutter access-token request](flutter-integration.md#access-token-login).
