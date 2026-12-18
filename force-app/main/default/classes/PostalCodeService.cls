public with sharing class PostalCodeService {

    public class LookupResult {

        public Boolean success = false;
        public String city;
        public String state;
        public Integer statusCode;
        public String errorType;
        public String errorMessage;
    }

    public static String getCountryCode(String country) {

        if (String.isBlank(country)) {
            return null;
        }

        country = country.trim().toLowerCase();

        Map<String, String> countryCodes =
            new Map<String, String>{
                'usa' => 'us',
                'united states' => 'us',
                'united states of america' => 'us',
                'india' => 'in',
                'france' => 'fr',
                'united kingdom' => 'gb',
                'uk' => 'gb',
                'canada' => 'ca',
                'germany' => 'de',
                'australia' => 'au'
            };

        if (countryCodes.containsKey(country)) {
            return countryCodes.get(country);
        }

        if (country.length() == 2) {
            return country;
        }

        return null;
    }

    public static LookupResult lookup(
        String postalCode,
        String country
    ) {

        LookupResult result = new LookupResult();

        String countryCode = getCountryCode(country);

        if (countryCode == null) {

            result.errorType = 'Unsupported Country';
            result.errorMessage = 'Unsupported country: ' + country;

            return result;
        }

        try {

            HttpRequest request = new HttpRequest();

            request.setEndpoint(
                'callout:PostalCodeAPI/' +
                countryCode + '/' +
                EncodingUtil.urlEncode(postalCode.trim(), 'UTF-8')
            );

            request.setMethod('GET');
            request.setTimeout(5000);

            Http http = new Http();
            HttpResponse response = http.send(request);

            result.statusCode = response.getStatusCode();

            if (result.statusCode != 200) {

                result.errorType = 'HTTP Error';
                result.errorMessage =
                    'Postal code API returned HTTP ' +
                    result.statusCode;

                return result;
            }

            Map<String, Object> body =
                (Map<String, Object>)
                JSON.deserializeUntyped(response.getBody());

            List<Object> places =
                (List<Object>) body.get('places');

            if (places == null || places.isEmpty()) {

                result.errorType = 'Invalid Response';
                result.errorMessage = 'No locations found.';

                return result;
            }

            Map<String, Object> place =
                (Map<String, Object>) places[0];

            result.city = (String) place.get('place name');
            result.state = (String) place.get('state');

            if (String.isBlank(result.city) ||
                String.isBlank(result.state)) {

                result.errorType = 'Invalid Response';
                result.errorMessage = 'City or state is missing.';

                return result;
            }

            result.success = true;

        } catch (CalloutException e) {

            result.errorType =
                e.getMessage().toLowerCase().contains('timed out')
                ? 'Timeout'
                : 'Unexpected Error';

            result.errorMessage = e.getMessage();

        } catch (Exception e) {

            result.errorType = 'Invalid Response';
            result.errorMessage = e.getMessage();
        }

        return result;
    }
}