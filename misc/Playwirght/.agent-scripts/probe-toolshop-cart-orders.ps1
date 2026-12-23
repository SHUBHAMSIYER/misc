# Purpose: Probe live Toolshop API for cart, favorites, invoices and role-restricted endpoints before writing Step 4 tests.
# Triggered by: user request "next" for Step 4 (API depth). Dummy data only. Prints statuses, never tokens/passwords.
$api = "https://api.practicesoftwaretesting.com"

function Call($method, $path, $body, $token) {
  $headers = @{ "Accept" = "application/json" }
  if ($token) { $headers["Authorization"] = "Bearer $token" }
  $args = @{ Method=$method; Uri="$api$path"; Headers=$headers; ContentType="application/json"; UseBasicParsing=$true }
  if ($null -ne $body) { $args["Body"] = ($body | ConvertTo-Json -Depth 6) }
  try { $r = Invoke-WebRequest @args; return @{ status=[int]$r.StatusCode; body=$r.Content } }
  catch { $resp=$_.Exception.Response; $t=""; if ($resp) { $t=(New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() }; return @{ status=[int]$resp.StatusCode; body=$t } }
}
function Short($r, $n=260) { "$($r.status) " + $r.body.Substring(0,[Math]::Min($n,$r.body.Length)) }

# --- user + token
$email = "probe.$([guid]::NewGuid().ToString('N').Substring(0,8))@example.com"
$pwd = "Zq!" + [guid]::NewGuid().ToString('N').Substring(0,10) + "#7Kx"
$null = Call POST "/users/register" @{ first_name="P"; last_name="U"; email=$email; password=$pwd; dob="1990-01-01"; phone="0987654321"; address=@{street="S 1";house_number="1";city="C";state="S";country="NL";postal_code="1234AA"} }
$token = ((Call POST "/users/login" @{email=$email;password=$pwd}).body | ConvertFrom-Json).access_token

# --- products
$prods = ((Call GET "/products" $null $null).body | ConvertFrom-Json).data
$inStock = $prods | ? { $_.in_stock } | Select -First 1
$outStock = ((Call GET "/products?page=1" $null $null).body | ConvertFrom-Json).data | ? { -not $_.in_stock } | Select -First 1
"in-stock product: $($inStock.id) price=$($inStock.price)"
"out-of-stock product found on page1: $([bool]$outStock)"

# --- cart
"--- create cart";                 $c = Call POST "/carts" $null $null; Short $c; $cartId = ($c.body | ConvertFrom-Json).id
"--- add item qty 2";              Short (Call POST "/carts/$cartId" @{product_id=$inStock.id; quantity=2} $null)
"--- get cart";                    $g = Call GET "/carts/$cartId" $null $null; Short $g 700
"--- add same item again qty 1";   Short (Call POST "/carts/$cartId" @{product_id=$inStock.id; quantity=1} $null)
"--- update quantity to 5";        Short (Call PUT "/carts/$cartId/product/quantity" @{product_id=$inStock.id; quantity=5} $null)
"--- add qty 0";                   Short (Call POST "/carts/$cartId" @{product_id=$inStock.id; quantity=0} $null)
"--- add qty -1";                  Short (Call POST "/carts/$cartId" @{product_id=$inStock.id; quantity=-1} $null)
"--- add unknown product";         Short (Call POST "/carts/$cartId" @{product_id="nope"; quantity=1} $null)
"--- add to unknown cart";         Short (Call POST "/carts/does-not-exist" @{product_id=$inStock.id; quantity=1} $null)
"--- get unknown cart";            Short (Call GET "/carts/does-not-exist" $null $null)
if ($outStock) { "--- add OUT-OF-STOCK product"; Short (Call POST "/carts/$cartId" @{product_id=$outStock.id; quantity=1} $null) }

# --- favorites
"--- favorites no token";          Short (Call GET "/favorites" $null $null)
"--- add favorite";                $f = Call POST "/favorites" @{product_id=$inStock.id} $token; Short $f
"--- list favorites";              Short (Call GET "/favorites" $null $token) 300
"--- add same favorite twice";     Short (Call POST "/favorites" @{product_id=$inStock.id} $token)

# --- invoices (checkout)
$inv = @{ billing_street="Street 1"; billing_city="City"; billing_state="State"; billing_country="NL"; billing_postal_code="1234AA"; payment_method="cash-on-delivery"; payment_details=@{}; cart_id=$cartId }
"--- invoice no token";            Short (Call POST "/invoices" $inv $null)
"--- invoice cash-on-delivery";    $i = Call POST "/invoices" $inv $token; Short $i 500
"--- invoice list";                Short (Call GET "/invoices" $null $token) 200
$bad = $inv.Clone(); $bad.Remove("billing_city")
"--- invoice missing billing_city"; $c2 = ((Call POST "/carts" $null $null).body | ConvertFrom-Json).id; $null = Call POST "/carts/$c2" @{product_id=$inStock.id; quantity=1} $null; $bad.cart_id=$c2; Short (Call POST "/invoices" $bad $token)
"--- invoice empty cart";         $c3 = ((Call POST "/carts" $null $null).body | ConvertFrom-Json).id; $e = $inv.Clone(); $e.cart_id=$c3; Short (Call POST "/invoices" $e $token)
"--- invoice bad payment method"; $c4 = ((Call POST "/carts" $null $null).body | ConvertFrom-Json).id; $null = Call POST "/carts/$c4" @{product_id=$inStock.id; quantity=1} $null; $p = $inv.Clone(); $p.cart_id=$c4; $p.payment_method="bitcoin"; Short (Call POST "/invoices" $p $token)

# --- role matrix (anonymous / customer)
foreach ($ep in @("GET /users","GET /reports/total-sales-of-years","GET /messages")) {
  $m,$p = $ep.Split(" ")
  "--- $ep  anonymous: $((Call $m $p $null $null).status)   customer: $((Call $m $p $null $token).status)"
}
"--- POST /brands anonymous: $((Call POST '/brands' @{name='x';slug='x'} $null $null).status)  customer: $((Call POST '/brands' @{name='x';slug='x'} $token).status)"
