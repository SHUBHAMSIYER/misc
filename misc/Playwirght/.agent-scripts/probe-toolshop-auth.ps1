# Purpose: Probe live Toolshop API (register, login, users/me, negative cases) to confirm contracts before building tests.
# Triggered by: user request "next" for Step 3 (API foundation). Uses dummy data only.
$api = "https://api.practicesoftwaretesting.com"
$email = "probe.$([guid]::NewGuid().ToString('N').Substring(0,8))@example.com"
$pwd = "Zq!" + [guid]::NewGuid().ToString('N').Substring(0,10) + "#7Kx"

function Call($method, $path, $body, $token) {
  $headers = @{ "Accept" = "application/json" }
  if ($token) { $headers["Authorization"] = "Bearer $token" }
  try {
    $r = Invoke-WebRequest -Method $method -Uri "$api$path" -Headers $headers -ContentType "application/json" -Body ($body | ConvertTo-Json -Depth 5) -UseBasicParsing
    return @{ status = [int]$r.StatusCode; body = $r.Content }
  } catch {
    $resp = $_.Exception.Response
    $text = ""
    if ($resp) { $text = (New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() }
    return @{ status = [int]$resp.StatusCode; body = $text }
  }
}

$user = @{ first_name="Probe"; last_name="User"; email=$email; password=$pwd; dob="1990-01-01";
  phone="0987654321"; address=@{ street="Street 1"; house_number="12"; city="City"; state="State"; country="NL"; postal_code="1234AA" } }

"--- register (valid)";            $r = Call POST "/users/register" $user; "$($r.status) $($r.body.Substring(0,[Math]::Min(300,$r.body.Length)))"
"--- register (duplicate email)";  $r = Call POST "/users/register" $user; "$($r.status) $($r.body.Substring(0,[Math]::Min(300,$r.body.Length)))"
"--- register (weak password)";    $bad = $user.Clone(); $bad.email = "weak.$email"; $bad.password = "abc"; $r = Call POST "/users/register" $bad; "$($r.status) $($r.body.Substring(0,[Math]::Min(300,$r.body.Length)))"
"--- login (valid)";               $r = Call POST "/users/login" @{ email=$email; password=$pwd }; $keys = ($r.body | ConvertFrom-Json); "$($r.status) token_type=$($keys.token_type) expires_in=$($keys.expires_in) has_token=$([bool]$keys.access_token)"
$token = $keys.access_token
"--- login (wrong password)";      $r = Call POST "/users/login" @{ email=$email; password="Wrong@12345" }; "$($r.status) $($r.body)"
"--- users/me (no token)";         $r = Call GET "/users/me" $null $null; "$($r.status) $($r.body)"
"--- users/me (token)";            $r = Call GET "/users/me" $null $token; "$($r.status) $($r.body.Substring(0,[Math]::Min(300,$r.body.Length)))"
"--- products/9999999 (bad id)";   $r = Call GET "/products/9999999" $null $null; "$($r.status) $($r.body)"
"--- products?between=price,1,20&sort=price"; $r = Call GET "/products?between=price,1,20&sort=price" $null $null; $j = $r.body | ConvertFrom-Json; "$($r.status) count=$($j.data.Count) prices=$(($j.data | % { $_.price }) -join ',')"
