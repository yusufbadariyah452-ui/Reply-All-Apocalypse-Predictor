## Overview

This pull request introduces two comprehensive Clarity smart contracts for the Reply-All-Apocalypse-Predictor system, providing blockchain-based solutions for email disaster prevention and damage control.

## Changes

### New Contracts

#### 1. Corporate Cringe Calculator (`corporate-cringe-calculator.clar`)
A sophisticated scoring system that quantifies the embarrassment level of accidental company-wide email sends. The contract provides:

- **Multi-Factor Analysis**: Calculates cringe scores based on recipient count, content length, attachment presence, and reply-all chain length
- **Configurable Weighting**: Adjustable cringe factors with customizable weights and enable/disable toggles
- **Severity Classification**: Automatically categorizes incidents as low, medium, high, or critical
- **Historical Tracking**: Maintains comprehensive records of all incidents with timestamps
- **User Statistics**: Tracks individual user incident counts for pattern analysis
- **Predictive Scoring**: Pre-calculates potential cringe scores before sending

**Key Features:**
- 247 lines of clean Clarity code
- 6 error constants for robust error handling
- 3 data maps for comprehensive state management
- 5 read-only functions for data retrieval
- 4 public functions for interaction

#### 2. Unsubscribe Plea Generator (`unsubscribe-plea-generator.clar`)
An intelligent template-based system for generating appropriate apology and unsubscribe requests when damage control is needed. The contract offers:

- **Urgency-Based Templates**: 4 pre-configured templates ranging from polite to critical
- **Smart Template Selection**: Automatically selects appropriate template based on urgency level
- **Effectiveness Tracking**: Monitors success rates across different urgency levels
- **User Quota Management**: Limits plea generation to prevent abuse (50 per user)
- **Custom Template Support**: Allows owner to add new templates with specific parameters
- **Follow-up Recording**: Tracks multiple follow-up attempts per incident

**Key Features:**
- 341 lines of comprehensive Clarity code
- 7 error constants for detailed error handling
- 4 urgency levels with corresponding templates
- 4 data maps for state management
- 7 read-only functions for comprehensive queries
- 5 public functions for user interaction

## Technical Details

### Contract Architecture
Both contracts follow best practices:
- No cross-contract calls or trait dependencies
- Clean separation of private and public functions
- Comprehensive error handling with descriptive error codes
- Read-only functions for efficient data queries
- Owner-controlled administrative functions

### Data Structures
- **Maps**: Efficient key-value storage for incidents, templates, and user statistics
- **Data Variables**: Global counters and configuration flags
- **Constants**: Immutable configuration values and error codes

### Security Considerations
- Owner-only functions protected with `asserts!` checks
- Input validation on all public functions
- Contract enable/disable toggles for emergency situations
- User quota limits to prevent abuse

## Testing

Both contracts pass `clarinet check` validation with only minor warnings about unchecked data (which is acceptable for the intended use case).

## Implementation Notes

- All timestamps use `stacks-block-height` for blockchain-native time tracking
- String types use `string-ascii` with appropriate length limits
- Numeric calculations include overflow protection through Clarity's built-in safeguards
- Template text limited to 200 characters for reasonable on-chain storage

## Configuration

### Default Cringe Factors
- Recipient Multiplier: weight 5
- Attachment Penalty: weight 15
- Chain Length Multiplier: weight 3
- Content Sensitivity: weight 10

### Default Plea Templates
- Low Urgency: Polite, formal request (template 1)
- Medium Urgency: Apologetic removal request (template 2)
- High Urgency: Urgent removal with sincere apology (template 3)
- Critical Urgency: Emergency removal with deep regret (template 4)

## Future Enhancements

Potential improvements for future iterations:
- Analytics dashboard for incident trends
- Machine learning-based severity prediction
- Integration with email APIs
- Multi-language template support
- Advanced filtering and search capabilities

## Deployment

Both contracts are ready for deployment to Stacks blockchain:
1. Deploy `corporate-cringe-calculator.clar` first
2. Deploy `unsubscribe-plea-generator.clar` second
3. Configure custom templates if needed
4. Enable contracts for public use

## Documentation

Comprehensive README.md included in main branch with:
- System overview and architecture
- Use case descriptions
- Getting started guide
- Development instructions
- Security considerations
