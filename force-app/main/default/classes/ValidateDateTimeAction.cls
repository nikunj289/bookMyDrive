/**
 * @description Invocable action to validate test drive date/time
 * @author Salesforce
 * @date 2026
 */
public with sharing class ValidateDateTimeAction {
    
    public class ValidateDateTimeRequest {
        @InvocableVariable(label='Requested DateTime' description='Proposed date and time for test drive' required=true)
        public DateTime requestedDateTime;
        
        @InvocableVariable(label='Dealer ID' description='Id of the dealer Account' required=true)
        public String dealerId;
    }
    
    public class ValidateDateTimeResponse {
        @InvocableVariable(label='Success' description='Whether the operation succeeded')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Is Valid' description='Whether the date/time is valid')
        public Boolean isValid;
        
        @InvocableVariable(label='Validation Message' description='Validation result message')
        public String validationMessage;
        
        @InvocableVariable(label='Suggested Times' description='Alternative time suggestions (comma-separated)')
        public String suggestedTimes;
        
        @InvocableVariable(label='Error Message' description='Error message if operation failed')
        public String errorMessage;
        
        @InvocableVariable(label='Error Type' description='Type of error that occurred')
        public String errorType;
    }
    
    @InvocableMethod(
        label='Validate Test Drive DateTime'
        description='Validates if the proposed date/time is available for booking'
        category='Test Drive Booking'
    )
    public static List<ValidateDateTimeResponse> execute(List<ValidateDateTimeRequest> requests) {
        List<ValidateDateTimeResponse> responses = new List<ValidateDateTimeResponse>();
        
        for (ValidateDateTimeRequest request : requests) {
            ValidateDateTimeResponse response = new ValidateDateTimeResponse();
            response.isSuccess = false;
            
            try {
                DateTimeValidationService.ValidationResult result = 
                    DateTimeValidationService.validateDateTime(
                        request.requestedDateTime,
                        (Id)request.dealerId
                    );
                
                response.isSuccess = true;
                response.isValid = result.isValid;
                response.validationMessage = result.message;
                
                if (!result.suggestedTimes.isEmpty()) {
                    List<String> timeStrings = new List<String>();
                    for (DateTime dt : result.suggestedTimes) {
                        timeStrings.add(dt.format('MM/dd/yyyy h:mm a'));
                    }
                    response.suggestedTimes = String.join(timeStrings, ', ');
                }
                
            } catch (Exception e) {
                response.isSuccess = false;
                response.errorMessage = e.getMessage();
                response.errorType = e.getTypeName();
            }
            
            responses.add(response);
        }
        
        return responses;
    }
}