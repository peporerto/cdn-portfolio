#!/bin/bash
DIST_ID=$(jq -r '.Distribution.Id' config/dist-output.json)

echo "Creating visual Dashboard..."
DASHBOARD_BODY='{"widgets":[{"type":"metric","x":0,"y":0,"width":12,"height":6,"properties":{"metrics":[["AWS/CloudFront","Requests","DistributionId","'$DIST_ID'","Region","Global"]],"period":300,"stat":"Sum","region":"us-east-1","title":"Global Traffic"}},{"type":"metric","x":12,"y":0,"width":12,"height":6,"properties":{"metrics":[["AWS/CloudFront","TotalErrorRate","DistributionId","'$DIST_ID'","Region","Global"]],"period":300,"stat":"Average","region":"us-east-1","title":"CDN Error %"}}]}'

aws cloudwatch put-dashboard --dashboard-name "Portfolio-Overview" --dashboard-body "$DASHBOARD_BODY"

echo "Dashboard 'Portfolio-Overview' ready in CloudWatch console."
