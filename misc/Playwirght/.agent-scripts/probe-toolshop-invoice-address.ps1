# Purpose: Find a billing address the Toolshop invoice endpoint accepts, and capture the invoice response shape.
# Triggered by: user request "next" for Step 4 (API depth). Creates dummy orders for a throwaway user only.
$api = "https://api.practicesoftwaretesting.com"
function Call($method, $path, $body, $token) {
  $headers = @{ "Accept" = "application/json" }; if ($token) { $headers["Authorization"] = "Bearer $token" }
  $a = @{ Method=$method; Uri="$api$path"; Headers=$headers; ContentType="application/json"; UseBasicParsing=$true }
  if ($null -ne $body) { $a["Body"] = ($body | ConvertTo-Json -Depth 6) }
  try { $r = Invoke-WebRequest @a; return @{ status=[int]$r.StatusCode; body=$r.Content } }
  catch { $resp=$_.Exception.Response; $t=""; if ($resp) { $t=(New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() }; return @{ status=[int]$resp.StatusCode; body=$t } }
}
$email = "probe.$([guid]::NewGuid().ToString('N').Substring(0,8))@example.com"
$pwd = "Zq!" + [guid]::NewGuid().ToString('N').Substring(0,10) + "#7Kx"
$null = Call POST "/users/register" @{ first_name="P"; last_name="U"; email=$email; password=$pwd; dob="1990-01-01"; phone="0987654321"; address=@{street="S 1";house_number="1";city="C";state="S";country="NL";postal_code="1234AA"} }
$token = ((Call POST "/users/login" @{email=$email;password=$pwd}).body | ConvertFrom-Json).access_token
$prod = (((Call GET "/products" $null $null).body | ConvertFrom-Json).data | ? { $_.in_stock } | Select -First 1)

$candidates = @(
  @{ city="Amsterdam"; state="Noord-Holland"; country="NL"; zip="1012AB" },
  @{ city="Amsterdam"; state="North Holland"; country="NL"; zip="1012AB" },
  @{ city="New York";  state="New York";      country="US"; zip="10001" },
  @{ city="London";    state="England";       country="GB"; zip="SW1A 1AA" },
  @{ city="Berlin";    state="Berlin";        country="DE"; zip="10115" },
  @{ city="Mumbai";    state="Maharashtra";   country="IN"; zip="400001" }
)
foreach ($c in $candidates) {
  $cart = ((Call POST "/carts" $null $null).body | ConvertFrom-Json).id
  $null = Call POST "/carts/$cart" @{product_id=$prod.id; quantity=1} $null
  $inv = @{ billing_street="Street 1"; billing_city=$c.city; billing_state=$c.state; billing_country=$c.country; billing_postal_code=$c.zip; payment_method="cash-on-delivery"; payment_details=@{}; cart_id=$cart }
  $r = Call POST "/invoices" $inv $token
  "$($c.city)/$($c.state)/$($c.country) -> $($r.status) $($r.body.Substring(0,[Math]::Min(420,$r.body.Length)))"
  if ($r.status -in 200,201) { break }
}
