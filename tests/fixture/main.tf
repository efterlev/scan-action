# Test fixture for the efterlev/scan-action self-test workflow.
# Contains one deliberate compliance gap per detector area so the action's
# end-to-end behavior (scan → findings-count > 0 → sticky comment) can be
# verified without drama.
#
# Do NOT copy this into a real Terraform codebase — it is deliberately
# non-compliant for test purposes.

# Deliberately missing: server_side_encryption_configuration
# Expected to trigger: aws.encryption_s3_at_rest (with encryption_state=absent)
resource "aws_s3_bucket" "test_logs" {
  bucket = "test-scan-action-fixture-logs"
}

# Deliberately using HTTP listener. Expected to trigger aws.tls_on_lb_listeners
# once that detector sees a clear HTTP protocol.
resource "aws_lb_listener" "test_http" {
  load_balancer_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/test/deadbeef"
  port              = 80
  protocol          = "HTTP"
  default_action {
    type = "forward"
  }
}
