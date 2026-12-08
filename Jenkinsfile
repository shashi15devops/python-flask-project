
pipeline {
    agent any

    environment {
        AWS_REGION = "ap-south-1"
        AWS_ACCOUNT_ID = "458781646744"
        ECR_REPO = "python-flask"
        IMAGE_TAG = "${BUILD_NUMBER}"
        ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
        FULL_IMAGE_NAME = "${ECR_REGISTRY}/${ECR_REPO}"
    }

    stages {
        stage("Checkout") {
            steps {
                checkout scm
            }
        }

        stage("Install Dependencies") {
            steps {
                sh '''
                    python3 -m venv .venv
                    .venv/bin/pip install --upgrade pip
                    .venv/bin/pip install -r requirements.txt
                    .venv/bin/pip install pytest
                '''
            }
        }

        stage("Unit Test") {
            steps {
                sh '''
                    .venv/bin/python -m pytest -v
                '''
            }
        }

        stage("Docker Build") {
            steps {
                sh '''
                    docker build -t $ECR_REPO:$IMAGE_TAG .
                '''
            }
        }

        stage("Login & Push to ECR") {
            steps {
                withAWS(credentials: 'aws-ecr-credentials', region: "${AWS_REGION}") {
                    sh """
                        aws ecr get-login-password --region ${AWS_REGION} |
                        docker login --username AWS --password-stdin ${ECR_REGISTRY}

                        docker tag ${ECR_REPO}:${IMAGE_TAG} ${FULL_IMAGE_NAME}:${IMAGE_TAG}

                        docker push ${FULL_IMAGE_NAME}:${IMAGE_TAG}
                    """
                }
            }
        }

        stage("GitOps Update") {
            steps {
                dir('gitops') {

                    git branch: 'main',
                        credentialsId: 'github-gitops-creds',
                        url: 'https://github.com/shashi15devops/python-flask-gitops.git'

                    withCredentials([
                        gitUsernamePassword(
                            credentialsId: 'github-gitops-creds',
                            gitToolName: 'Default'
                        )
                    ]) {
                        sh '''
                            git config user.email "shashi@gmail.com"
                            git config user.name "shashi"

                            MANIFEST_FILE="python-flask/values.yaml"

                            sed -i '/^image:/,/^[^ ]/ s|^  tag:.*|  tag: "'${IMAGE_TAG}'"|' "$MANIFEST_FILE"

                            echo "Updated image tag to ${IMAGE_TAG}"

                            git add "$MANIFEST_FILE"

                            if ! git diff --cached --quiet; then
                                git commit -m "ci: update Flask image tag to ${IMAGE_TAG}"
                                git push origin HEAD:main
                            else
                                echo "No image tag changes detected."
                            fi
                        '''
                    }
                }
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: Flask CI Pipeline completed successfully!'
            echo 'Docker image pushed to Amazon ECR.'
            echo 'GitOps repository updated successfully.'
        }

        failure {
            echo 'FAILED: Flask CI Pipeline failed!'
            echo 'Please check Jenkins console output.'
        }

        always {
            echo 'Jenkins Pipeline execution finished.'
        }
    }
}
