# Purpose: Probe the Toolshop checkout flow (postcode lookup -> invoice) and capture response shapes + validation rules.
# Triggered by: user request "next" for Step 4 (API depth). Creates dummy orders for a throwaway user only. No admin, no shared-data edits.
$api = "https://api.practicesoftwaretesting.com"
function Call($method, $path, $body, $token) {
  $headers = @{ "Accept" = "application/json" }; if ($token) { $headers["Authorization"] = "Bearer $token" }
  $a = @{ Method=$method; Uri="$api$path"; Headers=$headers; ContentType="application/json"; UseBasicParsing=$true }
  if ($null -ne $body) { $a["Body"] = ($body | ConvertTo-Json -Depth 6) }
  try { $r = Invoke-WebRequest @a; return @{ status=[int]$r.StatusCode; body=$r.Content } }
  catch { $resp=$_.Exception.Response; $t=""; if ($resp) { $t=(New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() }; return @{ status=[int]$resp.StatusCode; body=$t } }
}
function Short($r, $n=420) { "$($r.status) " + $r.body.Substring(0,[Math]::Min($n,$r.body.Length)) }

$email = "probe.$([guid]::NewGuid().ToString('N').Substring(0,8))@example.com"
$pwd = "Zq!" + [guid]::NewGuid().ToString('N').Substring(0,10) + "#7Kx"
$null = Call POST "/users/register" @{ first_name="P"; last_name="U"; email=$email; password=$pwd; dob="1990-01-01"; phone="0987654321"; address=@{street="S 1";house_number="1";city="C";state="S";country="NL";postal_code="1234AA"} }
$token = ((Call POST "/users/login" @{email=$email;password=$pwd}).body | ConvertFrom-Json).access_token
$all = ((Call GET "/products" $null $null).body | ConvertFrom-Json).data
$prod = $all | ? { $_.in_stock } | Select -First 1
$oos = $all | ? { -not $_.in_stock } | Select -First 1

$addr = (Call GET "/postcode-lookup?country=NL&postcode=1012AB&house_number=12" $null $null).body | ConvertFrom-Json
function NewCart($p, $qty) { $c = ((Call POST "/carts" $null $null).body | ConvertFrom-Json).id; if ($p) { $null = Call POST "/carts/$c" @{product_id=$p.id; quantity=$qty} $null }; return $c }
function Invoice($cart, $method, $details, $override) {
  $inv = @{ billing_street="$($addr.street) $($addr.house_number)"; billing_city=$addr.city; billing_state=$addr.state; billing_country=$addr.country; billing_postal_code=$addr.postcode; payment_method=$method; payment_details=$details; cart_id=$cart }
  if ($override) { foreach ($k in $override.Keys) { if ($null -eq $override[$k]) { $inv.Remove($k) } else { $inv[$k] = $override[$k] } } }
  return Call POST "/invoices" $inv $token
}

"--- COD, qty 2 (expected total = 2 x $($prod.price))"; $c = NewCart $prod 2; $r = Invoice $c "cash-on-delivery" @{} $null; Short $r 700
if ($r.status -in 200,201) { $iid = ($r.body | ConvertFrom-Json).id
  "--- get invoice by id";  Short (Call GET "/invoices/$iid" $null $token) 600
  "--- list invoices";      $l = Call GET "/invoices" $null $token; "$($l.status) total=$((($l.body | ConvertFrom-Json).total))"
  "--- invoice as anonymous"; Short (Call GET "/invoices/$iid" $null $null)
}
"--- credit-card valid-looking";   $c = NewCart $prod 1; Short (Invoice $c "credit-card" @{credit_card_number="1111-1111-1111-1111"; expiration_date="12/2030"; cvv="123"; card_holder_name="Auto Tester"} $null)
"--- credit-card missing details"; $c = NewCart $prod 1; Short (Invoice $c "credit-card" @{} $null)
"--- bank-transfer details";       $c = NewCart $prod 1; Short (Invoice $c "bank-transfer" @{bank_name="Test Bank"; account_name="Auto Tester"; account_number="1234567890"} $null)
"--- gift-card details";           $c = NewCart $prod 1; Short (Invoice $c "gift-card" @{gift_card_number="1234567890"; validation_code="1234"} $null)
"--- missing billing_city";        $c = NewCart $prod 1; Short (Invoice $c "cash-on-delivery" @{} @{billing_city=$null})
"--- invalid payment method";      $c = NewCart $prod 1; Short (Invoice $c "bitcoin" @{} $null)
"--- empty cart";                  $c = NewCart $null 0; Short (Invoice $c "cash-on-delivery" @{} $null)
"--- unknown cart";                Short (Invoice "does-not-exist" "cash-on-delivery" @{} $null)
if ($oos) { "--- checkout containing OUT-OF-STOCK product"; $c = NewCart $oos 1; Short (Invoice $c "cash-on-delivery" @{} $null) }
"--- same cart invoiced twice";    $c = NewCart $prod 1; $first = Invoice $c "cash-on-delivery" @{} $null; $second = Invoice $c "cash-on-delivery" @{} $null; "first=$($first.status) second=$((Short $second 200))"
"--- guest invoice endpoint exists"; Short (Call POST "/invoices/guest" @{} $null) 200
