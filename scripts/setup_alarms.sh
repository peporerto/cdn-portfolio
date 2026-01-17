
#!/bin/bash

API_NAME="SignedURLAPI"

EMAIL="YOUR EMAIL HERE"



echo "1. Creating notification topic (SNS)..."

TOPIC_ARN=$(aws sns create-topic --name "PortfolioAlert" --query 'TopicArn' --output text)



echo "2. Subscribing email to topic..."

aws sns subscribe --topic-arn "$TOPIC_ARN" --protocol email --notification-endpoint "$EMAIL"



echo "3. Creating CloudWatch Alarm..."

aws cloudwatch put-metric-alarm --alarm-name "APIErrorAlarm" --alarm-description "Alarm if signing API fails" --metric-name "5XXError" --namespace "AWS/ApiGateway" --statistic Sum --period 300 --threshold 2.0 --comparison-operator GreaterThanOrEqualToThreshold --dimensions Name=ApiName,Value=$API_NAME --evaluation-periods 1 --alarm-actions "$TOPIC_ARN"



echo "------------------------------------------------"

echo "Command sent. Check your email now: $EMAIL"

echo "------------------------------------------------"

