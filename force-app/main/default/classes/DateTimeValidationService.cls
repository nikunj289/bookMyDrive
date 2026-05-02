/**
 * @description Service class for date/time validation and availability checking.
 *              Validates business hours and booking conflicts.
 * @author Salesforce
 * @date 2026
 */
public with sharing class DateTimeValidationService {
    
    /**
     * @description Custom exception for date/time validation operations
     */
    public class DateTimeValidationException extends Exception {}
    
    // Business hours constants
    private static final Integer OPENING_HOUR = 9;  // 9 AM
    private static final Integer CLOSING_HOUR = 18; // 6 PM
    private static final Integer MIN_ADVANCE_HOURS = 24;
    private static final Integer BOOKING_DURATION_HOURS = 1;
    
    /**
     * @description Wrapper class for validation results
     */
    public class ValidationResult {
        public Boolean isValid { get; set; }
        public String message { get; set; }
        public List<DateTime> suggestedTimes { get; set; }
        
        public ValidationResult() {
            this.suggestedTimes = new List<DateTime>();
        }
    }
    
    /**
     * @description Validates if the requested date/time is available for booking
     * @param requestedDateTime The date/time to validate
     * @param dealerId The dealer location Id
     * @return ValidationResult with validation status and messages
     * @example
     * DateTime proposed = DateTime.newInstance(2026, 4, 22, 15, 0, 0);
     * ValidationResult result = DateTimeValidationService.validateDateTime(proposed, dealerId);
     * if (!result.isValid) {
     *     System.debug('Validation failed: ' + result.message);
     * }
     */
    public static ValidationResult validateDateTime(DateTime requestedDateTime, Id dealerId) {
        ValidationResult result = new ValidationResult();
        
        if (requestedDateTime == null) {
            result.isValid = false;
            result.message = 'Date/Time cannot be null';
            return result;
        }
        
        // Check if date is in the past
        if (requestedDateTime < DateTime.now()) {
            result.isValid = false;
            result.message = 'Cannot book test drive in the past';
            return result;
        }
        
        // Check minimum advance notice (24 hours)
        DateTime minDateTime = DateTime.now().addHours(MIN_ADVANCE_HOURS);
        if (requestedDateTime < minDateTime) {
            result.isValid = false;
            result.message = 'Test drive must be booked at least 24 hours in advance';
            result.suggestedTimes = getSuggestedTimes(dealerId, 3);
            return result;
        }
        
        // Check if it's a weekend (Sunday = 0, Saturday = 6)
        Date requestedDate = requestedDateTime.date();
        DateTime dtValue = requestedDateTime;
        String dayOfWeek = dtValue.format('u'); // ISO day of week (1=Mon, 7=Sun)
        
        if (dayOfWeek == '7') { // Sunday
            result.isValid = false;
            result.message = 'Test drives are not available on Sundays';
            result.suggestedTimes = getSuggestedTimes(dealerId, 3);
            return result;
        }
        
        // Check business hours
        Integer requestedHour = requestedDateTime.hour();
        if (requestedHour < OPENING_HOUR || requestedHour >= CLOSING_HOUR) {
            result.isValid = false;
            result.message = String.format(
                'Test drives are only available between {0} AM and {1} PM',
                new List<String>{ 
                    String.valueOf(OPENING_HOUR), 
                    String.valueOf(CLOSING_HOUR) 
                }
            );
            result.suggestedTimes = getAvailableTimeSlotsForDate(requestedDate, dealerId);
            return result;
        }
        
        // Check for booking conflicts if dealerId is provided
        if (dealerId != null) {
            Boolean hasConflict = checkBookingConflict(requestedDateTime, dealerId, null);
            if (hasConflict) {
                result.isValid = false;
                result.message = 'This time slot is already booked. Please choose another time.';
                result.suggestedTimes = getAvailableTimeSlotsForDate(requestedDate, dealerId);
                return result;
            }
        }
        
        // All validations passed
        result.isValid = true;
        result.message = 'Time slot is available';
        return result;
    }
    
    /**
     * @description Checks if there's a booking conflict at the specified time
     * @param requestedTime The date/time to check
     * @param dealerId The dealer location Id
     * @param vehicleId Optional vehicle Id to check specific vehicle availability
     * @return Boolean indicating if there's a conflict
     * @example
     * Boolean conflict = DateTimeValidationService.checkBookingConflict(proposedTime, dealerId, vehicleId);
     */
    public static Boolean checkBookingConflict(DateTime requestedTime, Id dealerId, Id vehicleId) {
        if (requestedTime == null || dealerId == null) {
            return false;
        }
        
        // Calculate time window (1 hour before and after)
        DateTime windowStart = requestedTime.addHours(-BOOKING_DURATION_HOURS);
        DateTime windowEnd = requestedTime.addHours(BOOKING_DURATION_HOURS);
        
        String queryStr = 
            'SELECT Id ' +
            'FROM Test_Drive__c ' +
            'WHERE Dealer__c = :dealerId ' +
            'AND Test_Drive_Date_Time__c >= :windowStart ' +
            'AND Test_Drive_Date_Time__c <= :windowEnd ' +
            'AND Status__c IN (\'Scheduled\', \'Inprogress\') ' +
            'WITH USER_MODE ' +
            'LIMIT 1';
        
        List<Test_Drive__c> conflicts = Database.query(queryStr);
        
        return !conflicts.isEmpty();
    }
    
    /**
     * @description Gets available time slots for a specific date
     * @param requestedDate The date to get available slots for
     * @param dealerId The dealer location Id
     * @return List of available DateTime slots
     * @example
     * List<DateTime> slots = DateTimeValidationService.getAvailableTimeSlotsForDate(Date.today().addDays(2), dealerId);
     */
    public static List<DateTime> getAvailableTimeSlotsForDate(Date requestedDate, Id dealerId) {
        List<DateTime> availableSlots = new List<DateTime>();
        
        if (requestedDate == null) {
            return availableSlots;
        }
        
        // Check if it's Sunday
        DateTime checkDt = DateTime.newInstance(requestedDate, Time.newInstance(12, 0, 0, 0));
        String dayOfWeek = checkDt.format('u');
        if (dayOfWeek == '7') {
            return availableSlots; // No slots on Sunday
        }
        
        // Generate hourly slots during business hours
        for (Integer hour = OPENING_HOUR; hour < CLOSING_HOUR; hour++) {
            DateTime slotTime = DateTime.newInstance(
                requestedDate, 
                Time.newInstance(hour, 0, 0, 0)
            );
            
            // Skip if in the past
            if (slotTime < DateTime.now().addHours(MIN_ADVANCE_HOURS)) {
                continue;
            }
            
            // Check for conflicts
            if (dealerId != null) {
                Boolean hasConflict = checkBookingConflict(slotTime, dealerId, null);
                if (!hasConflict) {
                    availableSlots.add(slotTime);
                }
            } else {
                availableSlots.add(slotTime);
            }
        }
        
        return availableSlots;
    }
    
    /**
     * @description Gets suggested future time slots
     * @param dealerId The dealer location Id
     * @param numberOfSlots Number of suggested slots to return
     * @return List of suggested DateTime slots
     */
    private static List<DateTime> getSuggestedTimes(Id dealerId, Integer numberOfSlots) {
        List<DateTime> suggestions = new List<DateTime>();
        
        Date searchDate = Date.today().addDays(1);
        Integer daysSearched = 0;
        Integer maxDaysToSearch = 14;
        
        while (suggestions.size() < numberOfSlots && daysSearched < maxDaysToSearch) {
            List<DateTime> slotsForDay = getAvailableTimeSlotsForDate(searchDate, dealerId);
            
            for (DateTime slot : slotsForDay) {
                if (suggestions.size() < numberOfSlots) {
                    suggestions.add(slot);
                } else {
                    break;
                }
            }
            
            searchDate = searchDate.addDays(1);
            daysSearched++;
        }
        
        return suggestions;
    }
}